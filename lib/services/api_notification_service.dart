import 'package:live_api_notification/live_api_notification.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';

/// A wrapper service to integrate live_api_notification with your app's API calls.
/// Provides easy methods for showing notifications from API responses.
class ApiNotificationService {
  static final ApiNotificationService _instance = ApiNotificationService._internal();
  factory ApiNotificationService() => _instance;
  ApiNotificationService._internal();

  /// Call an API with automatic offline queuing and notification handling
  /// This method handles everything internally - shows success/error notifications,
  /// queues for offline retry, etc. Returns void as the package handles notifications.
  static Future<void> callApiWithNotification({
    required String method,
    required String url,
    Map<String, String>? headers,
    Object? body,
    String? fallbackSuccessMessage,
    String? fallbackErrorMessage,
    BuildContext? context,
    Duration? duration,
    VoidCallback? onTap,
    String? actionLabel,
    LiveNotificationPosition? position,
    int? maxRetries,
  }) async {
    await LiveNotification.callApiWithOffline(
      method: method,
      url: url,
      headers: headers,
      body: body != null ? (body is String ? body : body.toString()) : null,
      context: context,
      fallbackSuccessMessage: fallbackSuccessMessage,
      fallbackErrorMessage: fallbackErrorMessage,
      duration: duration,
      onTap: onTap,
      actionLabel: actionLabel,
      position: position,
      maxRetries: maxRetries,
    );
  }

  /// Show a success notification from an API response
  static void showSuccessFromApi(dynamic responseData, {BuildContext? context, String? customMessage}) {
    if (customMessage != null) {
      LiveNotification.success(context: context, message: customMessage);
    } else {
      LiveNotification.fromApi(responseData);
    }
  }

  /// Show an error notification from an API response
  static void showErrorFromApi(dynamic responseData, {BuildContext? context, String? customMessage}) {
    if (customMessage != null) {
      LiveNotification.error(context: context, message: customMessage);
    } else {
      LiveNotification.errorFromApi(responseData);
    }
  }

  /// Show only success if API response indicates success
  static void showSuccessOnlyFromApi(dynamic responseData, {BuildContext? context, String? customMessage}) {
    if (customMessage != null) {
      LiveNotification.success(context: context, message: customMessage);
    } else {
      LiveNotification.successFromApi(responseData);
    }
  }

  /// Show only error if API response indicates error
  static void showErrorOnlyFromApi(dynamic responseData, {BuildContext? context, String? customMessage}) {
    if (customMessage != null) {
      LiveNotification.error(context: context, message: customMessage);
    } else {
      LiveNotification.errorFromApi(responseData);
    }
  }

  /// Show a warning notification
  static void showWarning(BuildContext? context, String message) {
    LiveNotification.warning(context: context, message: message);
  }

  /// Show an info notification
  static void showInfo(BuildContext? context, String message) {
    LiveNotification.info(context: context, message: message);
  }

  /// Show a guest prompt with action button
  static void showGuestPrompt({
    BuildContext? context,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    LiveNotification.guestPrompt(
      context: context,
      message: message,
      actionLabel: actionLabel,
      onSignUp: onAction,
    );
  }

  /// Dismiss the current notification
  static void dismiss() {
    LiveNotification.dismiss();
  }

  /// Extract message from any API response (returns nullable String)
  static String? extractMessage(dynamic responseData) {
    return LiveNotification.extractMessage(responseData);
  }

  /// Check if API response indicates success
  static bool isSuccessResponse(dynamic responseData) {
    return LiveNotification.isSuccessResponse(responseData);
  }

  // ==================== Offline Mode Helpers ====================

  /// Check if offline mode is enabled
  static bool get isOfflineModeEnabled => LiveNotification.isOfflineModeEnabled;

  /// Check if currently online
  static bool get isOnline => LiveNotification.isOnline;

  /// Check if sync is in progress
  static bool get isSyncing => LiveNotification.isSyncing;

  /// Get the number of queued offline requests
  static int get offlineQueueLength => LiveNotification.offlineQueueLength;

  /// Get all queued offline requests
  static List<dynamic> getOfflineQueue() => LiveNotification.getOfflineQueue();

  /// Manually trigger sync of offline queue
  static Future<void> syncOfflineQueue() => LiveNotification.syncOfflineQueue();

  /// Clear the offline queue
  static Future<void> clearOfflineQueue() => LiveNotification.clearOfflineQueue();

  /// Remove a specific item from offline queue
  static Future<void> removeOfflineQueueItem(String id) => LiveNotification.removeOfflineQueueItem(id);

  /// Dispose offline resources (call on app logout)
  static void disposeOffline() => LiveNotification.disposeOffline();

  /// Set callback for queue changes
  static void setQueueChangedCallback(VoidCallback callback) {
    LiveNotification.setOfflineQueueChangedCallback(callback);
  }
}

/// Convenience functions for common API patterns
class ApiNotifications {
  /// Call GET with notifications
  static Future<void> get({
    required String url,
    Map<String, String>? headers,
    String? successMessage,
    String? errorMessage,
    BuildContext? context,
  }) => ApiNotificationService.callApiWithNotification(
        method: 'GET',
        url: url,
        headers: headers,
        fallbackSuccessMessage: successMessage,
        fallbackErrorMessage: errorMessage,
        context: context,
      );

  /// Call POST with notifications
  static Future<void> post({
    required String url,
    Map<String, String>? headers,
    Object? body,
    String? successMessage,
    String? errorMessage,
    BuildContext? context,
  }) => ApiNotificationService.callApiWithNotification(
        method: 'POST',
        url: url,
        headers: headers,
        body: body,
        fallbackSuccessMessage: successMessage,
        fallbackErrorMessage: errorMessage,
        context: context,
      );

  /// Call PUT with notifications
  static Future<void> put({
    required String url,
    Map<String, String>? headers,
    Object? body,
    String? successMessage,
    String? errorMessage,
    BuildContext? context,
  }) => ApiNotificationService.callApiWithNotification(
        method: 'PUT',
        url: url,
        headers: headers,
        body: body,
        fallbackSuccessMessage: successMessage,
        fallbackErrorMessage: errorMessage,
        context: context,
      );

  /// Call DELETE with notifications
  static Future<void> delete({
    required String url,
    Map<String, String>? headers,
    String? successMessage,
    String? errorMessage,
    BuildContext? context,
  }) => ApiNotificationService.callApiWithNotification(
        method: 'DELETE',
        url: url,
        headers: headers,
        fallbackSuccessMessage: successMessage,
        fallbackErrorMessage: errorMessage,
        context: context,
      );
}