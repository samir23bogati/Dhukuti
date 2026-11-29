import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:live_api_notification/live_api_notification.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'routes/app_router.dart';
import 'auth/auth_state.dart';
import 'providers/user_provider.dart';
import 'providers/market_provider.dart';
import 'providers/payment_provider.dart';
import 'services/fcm_service.dart';
import 'services/app_update_service.dart';
import 'widgets/in_app_notification.dart';

/// Global navigator key for context-free notifications (live_api_notification)
final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Prefer edge-to-edge without coloring system bars (avoids deprecated
  // Window.setStatusBarColor / setNavigationBarColor on Android 15+).
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Initialize Hive for live_api_notification offline mode
  await Hive.initFlutter();

  await Firebase.initializeApp();
  await FCMService().initNotifications();

  // Initialize live_api_notification with offline mode support
  await _initLiveNotifications();

  // Check for app updates in background (non-blocking)
  _checkForAppUpdates();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthState()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => MarketProvider()),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
      ],
      child: const SuvhaInvestmentApp(),
    ),
  );
}

/// Check for app updates - non-blocking, runs after first frame
void _checkForAppUpdates() {
  // Schedule after first frame is rendered to avoid startup jank
  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Additional small delay to let UI settle
    Future.delayed(const Duration(milliseconds: 500), () {
      AppUpdateService().checkForUpdate(showNotification: false);
    });
  });
}

/// Initialize live_api_notification with both overlay and offline support
Future<void> _initLiveNotifications() async {
  // Initialize the notification overlay system
  LiveNotification.init(
    navigatorKey: navigatorKey,
    config: const LiveNotificationConfig(
      position: LiveNotificationPosition.top,
      duration: Duration(seconds: 4),
      animationDuration: Duration(milliseconds: 320),
      borderRadius: BorderRadius.all(Radius.circular(16)),
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderWidth: 0.8,
      maxWidth: 460.0,
      enableBlur: true,
      blurSigma: 12.0,
      dismissOnSwipe: true,
      maxLines: 3,
      // Custom colors matching your app theme
      successColor: Color(0xFF22A06B),   // Green for success
      errorColor: Color(0xFFE5484D),     // Red for errors
      warningColor: Color(0xFFF5A623),   // Amber for warnings
      infoColor: Color(0xFF2196F3),      // Blue for info
      defaultColor: Color(0xFF1E293B),
      textColor: Colors.white,
      successIcon: Icons.check_circle_rounded,
      errorIcon: Icons.error_rounded,
      warningIcon: Icons.warning_amber_rounded,
      infoIcon: Icons.info_outline_rounded,
      topSpacing: 14.0,
      bottomSpacing: 24.0,
    ),
  );

  // Initialize offline mode (queues failed API calls when offline, retries when online)
  await LiveNotification.initOffline(
    config: const LiveNotificationOfflineConfig(
      enabled: true,
      maxRetries: 3,
      baseRetryDelay: Duration(seconds: 2),
      maxRetryDelay: Duration(seconds: 30),
      showOfflineNotification: true,
      showRetryNotification: true,
      showExhaustedNotification: true,
      autoSyncOnConnectivity: true,
      maxQueueSize: 100,
      persistQueue: true,
      offlineMessage: 'Offline — request queued for retry',
      retryMessage: 'Connection restored. Retrying...',
      exhaustedMessage: 'Failed after max retries. Please try again.',
    ),
  );

  // Optional: Listen for offline queue changes to show badge in UI
  LiveNotification.setOfflineQueueChangedCallback(() {
    // Could trigger a UI update here if needed
    debugPrint('Offline queue changed. Length: ${LiveNotification.offlineQueueLength}');
  });
}

class SuvhaInvestmentApp extends StatefulWidget {
  const SuvhaInvestmentApp({super.key});

  @override
  State<SuvhaInvestmentApp> createState() => _SuvhaInvestmentAppState();
}

class _SuvhaInvestmentAppState extends State<SuvhaInvestmentApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthState>();
    _router = createRouter(authState);
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0B5F4B);

    // Use MaterialApp with navigatorKey for live_api_notification,
    // and Router widget with GoRouter's delegate for navigation.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Suvha Investment',
      navigatorKey: navigatorKey, // Required for context-free notifications
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
        ),
      ),
      themeMode: ThemeMode.system,
      // Use Router widget with GoRouter's delegate for navigation
      home: Router(
        routerDelegate: _router.routerDelegate,
        routeInformationParser: _router.routeInformationParser,
        routeInformationProvider: _router.routeInformationProvider,
        backButtonDispatcher: RootBackButtonDispatcher(),
      ),
      builder: (context, child) {
        // Wrap with UpgradeAlert for cross-platform update checks (iOS + Android fallback)
        final withUpgrade = AppUpdateService().getUpgraderWidget(child: child!);
        // Wrap with in-app notification overlay
        return InAppNotificationListener(child: withUpgrade);
      },
    );
  }
}