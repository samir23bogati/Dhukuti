import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:upgrader/upgrader.dart';
import 'package:live_api_notification/live_api_notification.dart';

/// Service to handle app updates - both Android In-App Updates (Play Store native)
/// and cross-platform version checking via upgrader.
class AppUpdateService {
  static final AppUpdateService _instance = AppUpdateService._internal();
  factory AppUpdateService() => _instance;
  AppUpdateService._internal();

  AppUpdateInfo? _updateInfo;
  bool _isChecking = false;
  bool _flexibleUpdateDownloaded = false;

  /// Current update info from Play Store
  AppUpdateInfo? get updateInfo => _updateInfo;
  bool get isChecking => _isChecking;
  bool get isUpdateAvailable => _updateInfo?.updateAvailability == UpdateAvailability.updateAvailable;
  bool get canImmediateUpdate => _updateInfo?.immediateUpdateAllowed == true;
  bool get canFlexibleUpdate => _updateInfo?.flexibleUpdateAllowed == true;

  /// Stream controller for update state changes
  final StreamController<AppUpdateState> _stateController = StreamController.broadcast();
  Stream<AppUpdateState> get stateStream => _stateController.stream;

  /// Shared upgrader instance
  final Upgrader _upgrader = Upgrader(
    // Disable auto-dialog display - we handle notifications via live_api_notification
    debugDisplayAlways: false,
    debugDisplayOnce: false,
    durationUntilAlertAgain: const Duration(hours: 24),
    debugLogging: kDebugMode,
  );

  /// Check for updates - works on Android (Play Store) and iOS (App Store via upgrader)
  Future<void> checkForUpdate({bool showNotification = true}) async {
    if (_isChecking) return;
    _isChecking = true;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _checkAndroidUpdate(showNotification: showNotification);
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _checkIosUpdate(showNotification: showNotification);
      } else {
        // For web/desktop, use upgrader which checks via HTTP
        await _checkViaUpgrader(showNotification: showNotification);
      }
    } catch (e) {
      debugPrint('AppUpdateService: Error checking for update: $e');
      if (showNotification) {
        LiveNotification.warning(message: 'Could not check for updates: $e');
      }
    } finally {
      _isChecking = false;
    }
  }

  /// Check for Android In-App Update (Play Store native)
  Future<void> _checkAndroidUpdate({bool showNotification = true}) async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      _updateInfo = info;

      _stateController.add(AppUpdateState(
        isUpdateAvailable: info.updateAvailability == UpdateAvailability.updateAvailable,
        updateInfo: info,
      ));

      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        debugPrint('AppUpdateService: Update available!');
        debugPrint('  - Version: ${info.clientVersionStalenessDays} days stale');
        debugPrint('  - Immediate allowed: ${info.immediateUpdateAllowed}');
        debugPrint('  - Flexible allowed: ${info.flexibleUpdateAllowed}');
        debugPrint('  - Update priority: ${info.updatePriority}');

        if (showNotification) {
          LiveNotification.info(
            message: 'A new version is available. Updating now...',
          );
        }

        // Auto-trigger immediate update if allowed and high priority
        if (info.immediateUpdateAllowed && info.updatePriority >= 5) {
          await performImmediateUpdate();
        } else if (info.flexibleUpdateAllowed) {
          // Start flexible update in background
          await startFlexibleUpdate();
        }
      } else if (showNotification) {
        LiveNotification.success(message: 'App is up to date!');
      }
    } catch (e) {
      debugPrint('AppUpdateService: Android update check failed: $e');
      // Fallback to upgrader if Play Core fails
      await _checkViaUpgrader(showNotification: showNotification);
    }
  }

  /// Check for iOS update via upgrader (App Store)
  Future<void> _checkIosUpdate({bool showNotification = true}) async {
    await _checkViaUpgrader(showNotification: showNotification);
  }

  /// Cross-platform check using upgrader package
  Future<void> _checkViaUpgrader({bool showNotification = true}) async {
    try {
      await _upgrader.initialize();
      await _upgrader.updateVersionInfo();
      
      final versionInfo = _upgrader.state.versionInfo;
      final hasUpdate = versionInfo != null && 
          versionInfo.appStoreVersion != null && 
          versionInfo.installedVersion != null &&
          versionInfo.appStoreVersion! > versionInfo.installedVersion!;
      
      if (versionInfo != null && showNotification) {
        if (hasUpdate) {
          LiveNotification.info(
            message: 'Version ${versionInfo.appStoreVersion} is available!',
          );
        } else {
          LiveNotification.success(message: 'App is up to date!');
        }
      }
    } catch (e) {
      debugPrint('AppUpdateService: Upgrader check failed: $e');
    }
  }

  /// Perform immediate update (full-screen, blocking)
  Future<void> performImmediateUpdate() async {
    try {
      debugPrint('AppUpdateService: Starting immediate update...');
      await InAppUpdate.performImmediateUpdate();
      // If this returns, update was cancelled or failed
    } catch (e) {
      debugPrint('AppUpdateService: Immediate update failed: $e');
      LiveNotification.error(message: 'Update failed: $e');
    }
  }

  /// Start flexible update (background download)
  Future<void> startFlexibleUpdate() async {
    try {
      debugPrint('AppUpdateService: Starting flexible update...');
      await InAppUpdate.startFlexibleUpdate();
      _flexibleUpdateDownloaded = true;
      _stateController.add(AppUpdateState(
        isUpdateAvailable: true,
        updateInfo: _updateInfo,
        flexibleUpdateReady: true,
      ));
      // Note: completeFlexibleUpdate is typically called when user accepts the update
      // or when app detects the download is complete via listener
    } catch (e) {
      debugPrint('AppUpdateService: Flexible update failed: $e');
      LiveNotification.error(message: 'Background update failed: $e');
    }
  }

  /// Complete flexible update (install downloaded update)
  Future<void> completeFlexibleUpdate() async {
    if (!_flexibleUpdateDownloaded) return;

    try {
      debugPrint('AppUpdateService: Completing flexible update...');
      await InAppUpdate.completeFlexibleUpdate();
      _flexibleUpdateDownloaded = false;
    } catch (e) {
      debugPrint('AppUpdateService: Complete flexible update failed: $e');
      LiveNotification.error(message: 'Install failed: $e');
    }
  }

  /// Get Upgrader widget - returns child directly (we handle notifications via live_api_notification)
  /// UpgradeAlert is not needed since we use live_api_notification for update dialogs
  Widget getUpgraderWidget({required Widget child, GlobalKey<NavigatorState>? navigatorKey}) {
    return child;
  }

  /// Dispose resources
  void dispose() {
    _stateController.close();
    _upgrader.dispose();
  }
}

/// Update state model
class AppUpdateState {
  final bool isUpdateAvailable;
  final AppUpdateInfo? updateInfo;
  final bool flexibleUpdateReady;

  AppUpdateState({
    required this.isUpdateAvailable,
    this.updateInfo,
    this.flexibleUpdateReady = false,
  });

  @override
  String toString() {
    return 'AppUpdateState(available: $isUpdateAvailable, flexibleReady: $flexibleUpdateReady)';
  }
}