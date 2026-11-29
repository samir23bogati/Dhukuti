import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Comprehensive notification service for the app.
/// Handles: in-app toasts, local notifications, push notifications, live activities.
class AppNotificationService {
  static final AppNotificationService _instance = AppNotificationService._internal();
  factory AppNotificationService() => _instance;
  AppNotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Stream controllers for in-app notifications
  final StreamController<AppNotification> _inAppNotifications =
      StreamController<AppNotification>.broadcast();
  Stream<AppNotification> get inAppNotifications => _inAppNotifications.stream;

  bool _initialized = false;

  /// Initialize the notification service
  Future<void> initialize({BuildContext? context}) async {
    if (_initialized) return;

    // Initialize timezone
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kathmandu'));

    // Initialize local notifications
    const androidInit = AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse: _onNotificationTapped,
    );

    // Create notification channels for Android
    await _createNotificationChannels();

    // Request permissions
    await _requestPermissions();

    // Initialize FCM
    await _initializeFCM();

    _initialized = true;
  }

  /// Create notification channels for Android
  Future<void> _createNotificationChannels() async {
    const channel = AndroidNotificationChannel(
      'payment_channel',
      'Payment Notifications',
      description: 'Notifications for payment status updates',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    const adminChannel = AndroidNotificationChannel(
      'admin_channel',
      'Admin Alerts',
      description: 'Important alerts for admin users',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    const generalChannel = AndroidNotificationChannel(
      'general_channel',
      'General Notifications',
      description: 'General app notifications',
      importance: Importance.defaultImportance,
      playSound: false,
      enableVibration: false,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(adminChannel);
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(generalChannel);
  }

  /// Request notification permissions
  Future<void> _requestPermissions() async {
    // Android 13+ permissions
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // iOS permissions
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

    // FCM permissions
    await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  /// Initialize Firebase Cloud Messaging
  Future<void> _initializeFCM() async {
    // Get FCM token
    final token = await _firebaseMessaging.getToken();
    debugPrint('FCM Token: $token');

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_handleBackgroundMessage);

    // Handle notification tap when app is in background/terminated
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Handle initial message if app was opened from terminated state
    final initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageOpenedApp(initialMessage);
    }
  }

  /// Handle foreground FCM messages
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Foreground FCM: ${message.notification?.title}');

    // Show local notification
    if (message.notification != null) {
      showLocalNotification(
        id: message.hashCode,
        title: message.notification!.title ?? 'Notification',
        body: message.notification!.body ?? '',
        payload: message.data.toString(),
        channelId: _getChannelIdForMessage(message),
      );
    }

    // Also show in-app notification
    if (message.data['inApp'] == 'true') {
      showInAppNotification(
        title: message.notification?.title ?? 'Notification',
        message: message.notification?.body ?? '',
        type: _parseNotificationType(message.data['type']),
      );
    }
  }

  /// Handle background FCM messages (static method for isolate)
  @pragma('vm:entry-point')
  static Future<void> _handleBackgroundMessage(RemoteMessage message) async {
    debugPrint('Background FCM: ${message.notification?.title}');
    // Background handling - could save to local storage, etc.
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    _handleNotificationPayload(response.payload);
  }

  /// Handle message opened from FCM
  void _handleMessageOpenedApp(RemoteMessage message) {
    debugPrint('Message opened app: ${message.data}');
    _handleNotificationPayload(message.data.toString());
  }

  /// Handle notification payload for navigation
  void _handleNotificationPayload(String? payload) {
    if (payload == null) return;
    // Navigate based on payload
    // Example: if payload contains 'transaction_id', navigate to transaction details
    // This would integrate with your GoRouter
  }

  /// Get channel ID based on message type
  String _getChannelIdForMessage(RemoteMessage message) {
    final type = message.data['type'] ?? 'general';
    switch (type) {
      case 'payment':
        return 'payment_channel';
      case 'admin':
        return 'admin_channel';
      default:
        return 'general_channel';
    }
  }

  /// Parse notification type from string
  AppNotificationType _parseNotificationType(String? type) {
    switch (type?.toLowerCase()) {
      case 'success':
        return AppNotificationType.success;
      case 'error':
        return AppNotificationType.error;
      case 'warning':
        return AppNotificationType.warning;
      case 'info':
        return AppNotificationType.info;
      default:
        return AppNotificationType.info;
    }
  }

  // ==================== PUBLIC API ====================

  /// Show an in-app notification (toast/snackbar style)
  void showInAppNotification({
    required String title,
    required String message,
    AppNotificationType type = AppNotificationType.info,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onTap,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _inAppNotifications.add(AppNotification(
      title: title,
      message: message,
      type: type,
      duration: duration,
      onTap: onTap,
      actionLabel: actionLabel,
      onAction: onAction,
    ));
  }

  /// Show a success in-app notification
  void showSuccess(String title, String message,
      {Duration duration = const Duration(seconds: 3),
      VoidCallback? onTap}) {
    showInAppNotification(
      title: title,
      message: message,
      type: AppNotificationType.success,
      duration: duration,
      onTap: onTap,
    );
  }

  /// Show an error in-app notification
  void showError(String title, String message,
      {Duration duration = const Duration(seconds: 5),
      String? actionLabel,
      VoidCallback? onAction}) {
    showInAppNotification(
      title: title,
      message: message,
      type: AppNotificationType.error,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Show a warning in-app notification
  void showWarning(String title, String message,
      {Duration duration = const Duration(seconds: 4)}) {
    showInAppNotification(
      title: title,
      message: message,
      type: AppNotificationType.warning,
      duration: duration,
    );
  }

  /// Show an info in-app notification
  void showInfo(String title, String message,
      {Duration duration = const Duration(seconds: 3)}) {
    showInAppNotification(
      title: title,
      message: message,
      type: AppNotificationType.info,
      duration: duration,
    );
  }

  /// Show a local system notification
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String channelId = 'general_channel',
    Priority priority = Priority.high,
    bool ongoing = false,
    bool autoCancel = true,
    List<AndroidNotificationAction>? actions,
    String? largeIcon,
    String? bigPicture,
    NotificationStyle? style,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      _getChannelName(channelId),
      channelDescription: _getChannelDescription(channelId),
      importance: Importance.high,
      priority: priority,
      ongoing: ongoing,
      autoCancel: autoCancel,
      actions: actions,
      largeIcon: largeIcon != null
          ? DrawableResourceAndroidBitmap(largeIcon)
          : null,
      styleInformation: _getStyleInformation(style, bigPicture),
      color: _getChannelColor(channelId),
      enableVibration: true,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.active,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(id, title, body, details, payload: payload);
  }

  /// Show payment-specific notification
  Future<void> showPaymentNotification({
    required String title,
    required String body,
    required String transactionId,
    required PaymentNotificationType type,
  }) async {
    final id = transactionId.hashCode;
    String channelId = 'payment_channel';

    List<AndroidNotificationAction> actions = [];
    if (type == PaymentNotificationType.paymentInitiated) {
      actions = [
        const AndroidNotificationAction('view_qr', 'View QR'),
        const AndroidNotificationAction('pay_now', 'Pay Now'),
      ];
    }

    await showLocalNotification(
      id: id,
      title: title,
      body: body,
      payload: 'transaction:$transactionId',
      channelId: channelId,
      actions: actions,
      style: NotificationStyle.bigText,
    );
  }

  /// Show admin notification
  Future<void> showAdminNotification({
    required String title,
    required String body,
    required String notificationId,
    String? transactionId,
  }) async {
    await showLocalNotification(
      id: notificationId.hashCode,
      title: title,
      body: body,
      payload: transactionId != null ? 'admin_transaction:$transactionId' : 'admin:$notificationId',
      channelId: 'admin_channel',
      priority: Priority.max,
      style: NotificationStyle.bigText,
    );
  }

  /// Schedule a notification for later
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    String channelId = 'general_channel',
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      _getChannelName(channelId),
      channelDescription: _getChannelDescription(channelId),
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotifications.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledDate, tz.local),
      details,
      payload: payload,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: null,
    );
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await _localNotifications.cancel(id);
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _localNotifications.cancelAll();
  }

  /// Get active notifications
  Future<List<ActiveNotification>> getActiveNotifications() async {
    final active = await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.getActiveNotifications();
    return active ?? [];
  }

  // ==================== HELPER METHODS ====================

  String _getChannelName(String channelId) {
    switch (channelId) {
      case 'payment_channel':
        return 'Payment Notifications';
      case 'admin_channel':
        return 'Admin Alerts';
      default:
        return 'General Notifications';
    }
  }

  String _getChannelDescription(String channelId) {
    switch (channelId) {
      case 'payment_channel':
        return 'Notifications for payment status updates';
      case 'admin_channel':
        return 'Important alerts for admin users';
      default:
        return 'General app notifications';
    }
  }

  Color _getChannelColor(String channelId) {
    switch (channelId) {
      case 'payment_channel':
        return const Color(0xFF22A06B); // Green
      case 'admin_channel':
        return const Color(0xFFE5484D); // Red
      default:
        return const Color(0xFF2196F3); // Blue
    }
  }

  StyleInformation? _getStyleInformation(
      NotificationStyle? style, String? bigPicture) {
    switch (style) {
      case NotificationStyle.bigText:
        return const BigTextStyleInformation('');
      case NotificationStyle.bigPicture:
        if (bigPicture != null) {
          return BigPictureStyleInformation(
            FilePathAndroidBitmap(bigPicture),
            largeIcon: const DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
          );
        }
        return null;
      case NotificationStyle.inbox:
        return const InboxStyleInformation([]);
      case NotificationStyle.messaging:
        // MessagingStyle requires specific constructor - skip for now
        return null;
      default:
        return null;
    }
  }

  /// Dispose resources
  void dispose() {
    _inAppNotifications.close();
  }
}

/// In-app notification model
class AppNotification {
  final String title;
  final String message;
  final AppNotificationType type;
  final Duration duration;
  final VoidCallback? onTap;
  final String? actionLabel;
  final VoidCallback? onAction;
  final DateTime timestamp;

  AppNotification({
    required this.title,
    required this.message,
    required this.type,
    this.duration = const Duration(seconds: 4),
    this.onTap,
    this.actionLabel,
    this.onAction,
  }) : timestamp = DateTime.now();

  Color get backgroundColor {
    switch (type) {
      case AppNotificationType.success:
        return const Color(0xFF22A06B);
      case AppNotificationType.error:
        return const Color(0xFFE5484D);
      case AppNotificationType.warning:
        return const Color(0xFFF5A623);
      case AppNotificationType.info:
        return const Color(0xFF2196F3);
    }
  }

  IconData get icon {
    switch (type) {
      case AppNotificationType.success:
        return Icons.check_circle_rounded;
      case AppNotificationType.error:
        return Icons.error_rounded;
      case AppNotificationType.warning:
        return Icons.warning_amber_rounded;
      case AppNotificationType.info:
        return Icons.info_rounded;
    }
  }
}

/// Notification types
enum AppNotificationType { success, error, warning, info }

/// Payment notification types
enum PaymentNotificationType {
  paymentInitiated,
  paymentSuccess,
  paymentFailed,
  paymentCancelled,
  userConfirmed,
  adminApproved,
  adminRejected,
}

/// Local notification styles
enum NotificationStyle { bigText, bigPicture, inbox, messaging }