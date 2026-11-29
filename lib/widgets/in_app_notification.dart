import 'dart:async';
import 'package:flutter/material.dart';
import 'package:suvha_investment/services/app_notification_service.dart';

/// A widget that listens to in-app notifications and displays them as overlays.
class InAppNotificationListener extends StatefulWidget {
  final Widget child;
  final bool showNotifications;

  const InAppNotificationListener({
    super.key,
    required this.child,
    this.showNotifications = true,
  });

  @override
  State<InAppNotificationListener> createState() => _InAppNotificationListenerState();
}

class _InAppNotificationListenerState extends State<InAppNotificationListener> {
  final List<AppNotification> _notifications = [];
  StreamSubscription<AppNotification>? _subscription;
  final GlobalKey<OverlayState> _overlayKey = GlobalKey<OverlayState>();

  @override
  void initState() {
    super.initState();
    if (widget.showNotifications) {
      _subscription = AppNotificationService().inAppNotifications.listen(_handleNotification);
    }
  }

  void _handleNotification(AppNotification notification) {
    if (!mounted) return;
    
    setState(() {
      _notifications.add(notification);
    });

    // Auto-remove after duration
    Future.delayed(notification.duration, () {
      if (mounted) {
        setState(() {
          _notifications.remove(notification);
        });
      }
    });
  }

  void _removeNotification(AppNotification notification) {
    setState(() {
      _notifications.remove(notification);
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: _overlayKey,
      children: [
        widget.child,
        if (_notifications.isNotEmpty)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Column(
              children: _notifications
                  .map((notification) => _NotificationCard(
                        notification: notification,
                        onDismiss: () => _removeNotification(notification),
                      ))
                  .toList(),
            ),
          ),
      ],
    );
  }
}

/// Individual notification card
class _NotificationCard extends StatefulWidget {
  final AppNotification notification;
  final VoidCallback onDismiss;

  const _NotificationCard({
    required this.notification,
    required this.onDismiss,
  });

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notification = widget.notification;
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            color: notification.backgroundColor,
            child: InkWell(
              onTap: () {
                notification.onTap?.call();
                widget.onDismiss();
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      notification.icon,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            notification.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (notification.message.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              notification.message,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                          if (notification.actionLabel != null) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () {
                                notification.onAction?.call();
                                widget.onDismiss();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: Colors.white.withValues(alpha: 0.2),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                notification.actionLabel!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: widget.onDismiss,
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A simpler toast-style notification for quick messages
class AppToast {
  static void show(BuildContext context, {
    required String message,
    AppNotificationType type = AppNotificationType.info,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onTap,
  }) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.clearSnackBars();
    
    Color backgroundColor;
    IconData icon;
    switch (type) {
      case AppNotificationType.success:
        backgroundColor = const Color(0xFF22A06B);
        icon = Icons.check_circle_rounded;
        break;
      case AppNotificationType.error:
        backgroundColor = const Color(0xFFE5484D);
        icon = Icons.error_rounded;
        break;
      case AppNotificationType.warning:
        backgroundColor = const Color(0xFFF5A623);
        icon = Icons.warning_amber_rounded;
        break;
      case AppNotificationType.info:
        backgroundColor = const Color(0xFF2196F3);
        icon = Icons.info_rounded;
        break;
    }

    scaffoldMessenger.showSnackBar(SnackBar(
      content: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
      backgroundColor: backgroundColor,
      duration: duration,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      action: duration.inSeconds > 3
          ? SnackBarAction(
              label: 'DISMISS',
              textColor: Colors.white,
              onPressed: () => scaffoldMessenger.hideCurrentSnackBar(),
            )
          : null,
    ));
    
    // Handle onTap separately if provided
    if (onTap != null) {
      // Note: SnackBar doesn't support onTap directly.
      // You would need a GestureDetector wrapper for that.
    }
  }

  static void success(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 3), VoidCallback? onTap}) {
    show(context, message: message, type: AppNotificationType.success, duration: duration, onTap: onTap);
  }

  static void error(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 5), VoidCallback? onTap}) {
    show(context, message: message, type: AppNotificationType.error, duration: duration, onTap: onTap);
  }

  static void warning(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 4), VoidCallback? onTap}) {
    show(context, message: message, type: AppNotificationType.warning, duration: duration, onTap: onTap);
  }

  static void info(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 3), VoidCallback? onTap}) {
    show(context, message: message, type: AppNotificationType.info, duration: duration, onTap: onTap);
  }
}