import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_state.dart';
import '../utils/auth_rate_limiter.dart';

class EmailVerificationPage extends StatefulWidget {
  const EmailVerificationPage({super.key});

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  bool _checking = false;
  bool _resending = false;
  String? _message;
  String? _error;
  int _cooldownSeconds = 0;
  bool _canResend = true;

  @override
  void initState() {
    super.initState();
    _checkRateLimit();
  }

  void _checkRateLimit() {
    final auth = context.read<AuthState>();
    final email = auth.user?.email;
    if (email != null) {
      final cooldown = AuthRateLimiter.cooldownRemaining(email);
      if (cooldown != null) {
        setState(() {
          _canResend = false;
          _cooldownSeconds = cooldown.inSeconds;
        });
        _startCooldownTimer();
      }
    }
  }

  void _startCooldownTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() => _cooldownSeconds--);
        if (_cooldownSeconds <= 0) {
          _canResend = true;
          return false;
        }
        return true;
      }
      return false;
    });
  }

  Future<void> _checkVerified() async {
    setState(() {
      _checking = true;
      _message = null;
      _error = null;
    });
    final auth = context.read<AuthState>();
    try {
      await auth.reloadUser();
      if (!mounted) return;
      if (auth.isEmailVerified) {
        // Router will auto-navigate to dashboard
      } else {
        setState(() => _message = 'Email not verified yet. Check your inbox and spam folder.');
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _friendlyError(e.code));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    final auth = context.read<AuthState>();
    final email = auth.user?.email;
    if (email == null) return;

    // Check rate limit
    if (!AuthRateLimiter.canAttempt(email)) {
      final cooldown = AuthRateLimiter.cooldownRemaining(email);
      setState(() => _error = 'Too many requests. Try again in ${cooldown?.inMinutes ?? 1} minute(s).');
      return;
    }

    setState(() {
      _resending = true;
      _message = null;
      _error = null;
    });

    try {
      await auth.sendEmailVerification();
      AuthRateLimiter.recordAttempt(email);
      
      if (mounted) {
        setState(() {
          _message = 'Verification email sent! Check inbox and spam/junk folder.';
          _canResend = false;
          _cooldownSeconds = 60;
        });
        _startCooldownTimer();
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _friendlyError(e.code));
    } catch (e) {
      setState(() => _error = 'Failed to send email. Check connection and try again.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'too-many-requests':
        return 'Too many requests. Please wait a few minutes.';
      case 'user-not-found':
        return 'Account not found. Please sign up again.';
      default:
        return 'Error: $code. Please try again.';
    }
  }

  Future<void> _signOut() async {
    await context.read<AuthState>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final email = context.watch<AuthState>().user?.email ?? '';

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: size.width * 0.06,
              vertical: size.height * 0.03,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: size.width > 600 ? 420 : size.width),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mark_email_unread_outlined,
                    size: size.width * 0.18,
                    color: colors.primary,
                  ),
                  SizedBox(height: size.height * 0.02),
                  Text(
                    'Verify your email',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                      fontSize: size.width * 0.055,
                    ),
                  ),
                  SizedBox(height: size.height * 0.012),
                  Text(
                    'We sent a verification link to',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontSize: size.width * 0.035,
                    ),
                  ),
                  SizedBox(height: size.height * 0.006),
                  Text(
                    email,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.primary,
                      fontSize: size.width * 0.04,
                    ),
                  ),
                  SizedBox(height: size.height * 0.03),
                  
                  // Status messages
                  if (_message != null) ...[
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(size.width * 0.04),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(size.width * 0.03),
                      ),
                      child: Text(
                        _message!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSecondaryContainer,
                          fontSize: size.width * 0.033,
                        ),
                      ),
                    ),
                    SizedBox(height: size.height * 0.02),
                  ],
                  if (_error != null) ...[
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(size.width * 0.04),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(size.width * 0.03),
                      ),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                          fontSize: size.width * 0.033,
                        ),
                      ),
                    ),
                    SizedBox(height: size.height * 0.02),
                  ],

                  // Check verification button
                  SizedBox(
                    width: double.infinity,
                    height: size.height * 0.06,
                    child: FilledButton(
                      onPressed: _checking ? null : _checkVerified,
                      child: _checking
                          ? SizedBox(
                              width: size.width * 0.05,
                              height: size.width * 0.05,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimary,
                              ),
                            )
                          : Text(
                              'I verified my email',
                              style: TextStyle(fontSize: size.width * 0.038),
                            ),
                    ),
                  ),
                  SizedBox(height: size.height * 0.015),

                  // Resend button
                  SizedBox(
                    width: double.infinity,
                    height: size.height * 0.06,
                    child: OutlinedButton(
                      onPressed: (!_canResend || _resending) ? null : _resend,
                      child: _resending
                          ? SizedBox(
                              width: size.width * 0.05,
                              height: size.width * 0.05,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.primary,
                              ),
                            )
                          : Text(
                              _canResend
                                  ? 'Resend verification email'
                                  : 'Resend in $_cooldownSeconds s',
                              style: TextStyle(fontSize: size.width * 0.038),
                            ),
                    ),
                  ),
                  SizedBox(height: size.height * 0.02),

                  // Help text
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(size.width * 0.04),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(size.width * 0.03),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '💡 Not receiving the email?',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                        SizedBox(height: size.height * 0.01),
                        Text(
                          '• Check spam, junk, and promotions folders\n'
                          '• Wait 2-3 minutes for delivery\n'
                          '• Ensure email address is correct\n'
                          '• Try resending after 1 minute',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: size.height * 0.02),

                  TextButton(
                    onPressed: _signOut,
                    child: Text(
                      'Use a different account',
                      style: TextStyle(fontSize: size.width * 0.035),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}