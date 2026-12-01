import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

enum AuthPhase {
  initializing,
  signedOut,
  emailUnverified,
  signedIn,
}

class AuthState extends ChangeNotifier {
  AuthState({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance {
    _subscription = _auth.authStateChanges().listen(_applyUser);
  }

  final FirebaseAuth _auth;
  StreamSubscription<User?>? _subscription;

  AuthPhase phase = AuthPhase.initializing;
  User? user;

  bool get isLoggedIn => user != null;
  bool get isEmailVerified => user?.emailVerified == true;

  void _applyUser(User? next) {
    user = next;
    if (next == null) {
      phase = AuthPhase.signedOut;
    } else if (!next.emailVerified) {
      phase = AuthPhase.emailUnverified;
    } else {
      phase = AuthPhase.signedIn;
    }
    notifyListeners();
  }

  Future<void> reloadUser() async {
    final current = _auth.currentUser;
    if (current == null) {
      _applyUser(null);
      return;
    }
    await current.reload();
    _applyUser(_auth.currentUser);
  }

  /// Enhanced email verification with retry logic for transient errors
  Future<void> sendEmailVerification({int retryCount = 0}) async {
    final current = _auth.currentUser;
    if (current == null) {
      print('❌ [AuthState] No current user for sendEmailVerification');
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No signed-in user',
      );
    }

    try {
      print('🔄 [AuthState] Sending email verification (attempt ${retryCount + 1})');
      await current.sendEmailVerification();
      print('✅ [AuthState] Verification email sent');
    } on FirebaseAuthException catch (e) {
      print('❌ [AuthState] Verification email failed: ${e.code} - ${e.message}');
      
      // Retry on transient errors (network, rate limit, internal)
      if (retryCount < 2 && _isTransientError(e.code)) {
        await Future.delayed(Duration(seconds: 2 * (retryCount + 1)));
        return sendEmailVerification(retryCount: retryCount + 1);
      }
      rethrow;
    }
  }

  /// Enhanced password reset with retry logic
  Future<void> sendPasswordResetEmail(String email, {int retryCount = 0}) async {
    try {
      print('🔄 [AuthState] Sending password reset (attempt ${retryCount + 1})');
      await _auth.sendPasswordResetEmail(email: email.trim());
      print('✅ [AuthState] Password reset email sent');
    } on FirebaseAuthException catch (e) {
      print('❌ [AuthState] Password reset failed: ${e.code} - ${e.message}');
      
      if (retryCount < 2 && _isTransientError(e.code)) {
        await Future.delayed(Duration(seconds: 2 * (retryCount + 1)));
        return sendPasswordResetEmail(email, retryCount: retryCount + 1);
      }
      rethrow;
    }
  }

  bool _isTransientError(String code) {
    return [
      'network-request-failed',
      'too-many-requests',
      'internal-error',
      'operation-not-allowed',
    ].contains(code);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
