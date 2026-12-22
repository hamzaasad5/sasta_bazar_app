import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:sasta_bazar/core/providers/review_provider.dart';
import 'package:sasta_bazar/core/providers/wishlist_provider.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/cart_provider.dart';
import 'core/providers/product_provider.dart';
import 'core/providers/category_provider.dart'; // Make sure this import exists
import 'core/providers/order_provider.dart';
import 'core/providers/reel_provider.dart';
import 'core/providers/banner_provider.dart';
import 'core/providers/address_provider.dart';
import 'core/providers/settings_provider.dart';
import 'core/routes/app_router.dart';
import 'core/routes/app_navigation.dart';
import 'core/services/firebase_service.dart';
import 'core/services/image_storage_service.dart';
import 'core/services/video_storage_service.dart';
import 'core/services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppStartup());
}

Future<void> _initializeFirebaseServices() async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  final preferences = await SharedPreferences.getInstance();
  final analyticsEnabled =
      preferences.getBool('analytics_collection_enabled') ?? false;
  await FirebaseAnalytics.instance
      .setAnalyticsCollectionEnabled(analyticsEnabled);
  await FirebaseService.initialize();
  await PushNotificationService.initialize();
}

Future<void> _initializeLocalMediaCaches() async {
  await Future.wait([
    ImageStorageService.initialize(),
    VideoStorageService.initialize(),
  ]);
}

class AppStartup extends StatefulWidget {
  const AppStartup({super.key});

  @override
  State<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<AppStartup> {
  bool _ready = false;
  bool _retrying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _retrying = true;
      _error = null;
    });
    try {
      await _initializeFirebaseServices();
      unawaited(_initializeLocalMediaCaches());
      if (mounted) setState(() => _ready = true);
    } catch (error, stack) {
      debugPrint('App startup failed: $error');
      debugPrintStack(stackTrace: stack);
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const MyApp();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/sasta_bazar_logo.png',
                      height: 120),
                  const SizedBox(height: 24),
                  const Text('Everyday finds. Thoughtfully priced.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.secondaryColor)),
                  const SizedBox(height: 28),
                  if (_error == null) ...[
                    const SizedBox(
                        width: 112,
                        child: LinearProgressIndicator(minHeight: 3)),
                    const SizedBox(height: 14),
                    const Text('Getting your store ready…'),
                  ] else ...[
                    const Text('Unable to start Sasta Bazar',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    const Text(
                        'App services could not be initialized. Check your connection and try again.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _retrying ? null : _start,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProxyProvider<SettingsProvider, CartProvider>(
          create: (_) => CartProvider(),
          update: (_, settings, cart) => cart!..setSettingsProvider(settings),
        ),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
        ChangeNotifierProvider(create: (_) => ReviewProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => ReelProvider()),
        ChangeNotifierProvider(create: (_) => BannerProvider()),
        ChangeNotifierProvider(create: (_) => AddressProvider()),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView();
  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  late final GoRouter _router;
  late final AppBackButtonDispatcher _backDispatcher;
  late final AuthProvider _authProvider;
  void _handleNotificationTap() {
    final data = PushNotificationService.openedNotification.value;
    if (data == null || !mounted) return;
    PushNotificationService.openedNotification.value = null;
    final isOrder = data['kind'] == 'order';
    _router.go(isOrder
        ? (_authProvider.isAdmin
            ? AppRoutesConst.adminOrders
            : AppRoutesConst.orders)
        : (_authProvider.isAdmin
            ? AppRoutesConst.adminDashboard
            : AppRoutesConst.home));
  }

  @override
  void initState() {
    super.initState();
    _authProvider = context.read<AuthProvider>();
    _router = AppRouter.create(_authProvider);
    _backDispatcher = AppBackButtonDispatcher(_router);
    PushNotificationService.openedNotification.addListener(
      _handleNotificationTap,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pendingTap = PushNotificationService.takePendingTap();
      if (pendingTap != null) {
        PushNotificationService.openedNotification.value = pendingTap;
      }
    });
  }

  @override
  void dispose() {
    PushNotificationService.openedNotification.removeListener(
      _handleNotificationTap,
    );
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Sasta Bazar',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        routerDelegate: _router.routerDelegate,
        routeInformationParser: _router.routeInformationParser,
        routeInformationProvider: _router.routeInformationProvider,
        backButtonDispatcher: _backDispatcher,
        builder: (context, child) => SafeArea(
          child: child ?? const SizedBox.shrink(),
        ),
      );
}
