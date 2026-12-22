import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PushNotificationService {
  PushNotificationService._();

  static const _region = 'asia-south1';
  static const _channelId = 'order_updates';
  static const _channelName = 'Order updates';
  static final _messaging = FirebaseMessaging.instance;
  static final _functions = FirebaseFunctions.instanceFor(region: _region);
  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static final ValueNotifier<Map<String, dynamic>?> openedNotification =
      ValueNotifier(null);

  static Map<String, dynamic>? _pendingTap;
  static String? _registeredToken;
  static bool _initialized = false;
  static bool _pushEnabled = true;
  static final Map<String, bool> _preferences = {
    'orderUpdates': true,
    'deliveryNotifications': true,
    'marketing': true,
  };

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      _pushEnabled = preferences.getBool('push_notifications_enabled') ?? true;
      _preferences['orderUpdates'] =
          preferences.getBool('push_orderUpdates_enabled') ?? true;
      _preferences['deliveryNotifications'] =
          preferences.getBool('push_deliveryNotifications_enabled') ?? true;
      _preferences['marketing'] =
          preferences.getBool('push_marketing_enabled') ?? true;
    } catch (error) {
      debugPrint('Could not load push preferences: $error');
    }

    if (kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('ic_stat_notification');
      const iosSettings = DarwinInitializationSettings();
      await _localNotifications.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload == null || payload.isEmpty) return;
          try {
            _handleTap(Map<String, dynamic>.from(jsonDecode(payload) as Map));
          } catch (error) {
            debugPrint('Could not open notification payload: $error');
          }
        },
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: 'Order confirmations and order status updates',
            importance: Importance.high,
          ));

      await _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );
      FirebaseMessaging.onMessage.listen(
        (message) => unawaited(_showForegroundNotification(message)),
        onError: (Object error) =>
            debugPrint('Foreground push listener failed: $error'),
      );
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _handleTap(message.data),
        onError: (Object error) =>
            debugPrint('Notification tap listener failed: $error'),
      );
      _messaging.onTokenRefresh.listen((token) {
        if (_pushEnabled) {
          unawaited(_registerToken(token).catchError((Object error) {
            debugPrint('FCM token refresh registration failed: $error');
          }));
        }
      });

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) _pendingTap = initialMessage.data;
      _initialized = true;
    } catch (error, stack) {
      debugPrint('Push notification initialization failed: $error');
      debugPrintStack(stackTrace: stack);
    }
  }

  static bool get isPushEnabled => _pushEnabled;

  static bool isPreferenceEnabled(String key) => _preferences[key] ?? true;

  static Map<String, dynamic>? takePendingTap() {
    final tap = _pendingTap;
    _pendingTap = null;
    return tap;
  }

  static Future<void> registerCurrentDevice() async {
    if (kIsWeb || !_supportsPushOnCurrentPlatform || !_pushEnabled) return;
    try {
      final permission = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _pushEnabled =
          permission.authorizationStatus == AuthorizationStatus.authorized ||
              permission.authorizationStatus == AuthorizationStatus.provisional;
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('push_notifications_enabled', _pushEnabled);
      if (!_pushEnabled) return;

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // APNs may not be ready immediately after a fresh install.
        for (var attempt = 0; attempt < 10; attempt++) {
          if (await _messaging.getAPNSToken() != null) break;
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        if (await _messaging.getAPNSToken() == null) return;
      }

      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) await _registerToken(token);
    } catch (error, stack) {
      debugPrint('FCM token registration failed: $error');
      debugPrintStack(stackTrace: stack);
    }
  }

  static Future<bool> setPushEnabled(bool enabled) async {
    if (kIsWeb || !_supportsPushOnCurrentPlatform) return false;
    if (enabled) {
      final permission = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final allowed =
          permission.authorizationStatus == AuthorizationStatus.authorized ||
              permission.authorizationStatus == AuthorizationStatus.provisional;
      if (!allowed) return false;
      _pushEnabled = true;
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('push_notifications_enabled', true);
      await registerCurrentDevice();
      return true;
    }

    _pushEnabled = false;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('push_notifications_enabled', false);
    final token = _registeredToken ?? await _messaging.getToken();
    if (token != null) {
      await _call('registerPushToken', {
        'token': token,
        'enabled': false,
        'platform': defaultTargetPlatform.name,
      });
    }
    return true;
  }

  static Future<void> setPreference(String key, bool enabled) async {
    if (!_preferences.containsKey(key)) return;
    _preferences[key] = enabled;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('push_${key}_enabled', enabled);
    if (_registeredToken != null) {
      await _registerToken(_registeredToken!);
    }
  }

  static Future<void> unregisterCurrentDevice() async {
    final token = _registeredToken;
    if (token == null) return;
    try {
      await _call('unregisterPushToken', {'token': token});
    } catch (error) {
      debugPrint('Could not unlink FCM token during sign out: $error');
    } finally {
      _registeredToken = null;
    }
  }

  static Future<int> sendAnnouncement({
    required String title,
    required String body,
  }) async {
    final result = await _call('sendAdminAnnouncement', {
      'title': title.trim(),
      'body': body.trim(),
    });
    final data = Map<String, dynamic>.from(result.data as Map);
    return (data['deliveredDevices'] as num?)?.toInt() ?? 0;
  }

  static Future<void> _registerToken(String token) async {
    if (!_pushEnabled) return;
    await _call('registerPushToken', {
      'token': token,
      'enabled': true,
      'platform': defaultTargetPlatform.name,
      'preferences': Map<String, bool>.from(_preferences),
    });
    _registeredToken = token;
  }

  static Future<HttpsCallableResult<dynamic>> _call(
    String name,
    Map<String, dynamic> data,
  ) =>
      _functions.httpsCallable(name).call(data);

  static bool get _supportsPushOnCurrentPlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _localNotifications.show(
      (message.messageId ?? '${DateTime.now().microsecondsSinceEpoch}')
              .hashCode &
          0x7fffffff,
      notification.title ?? 'Sasta Bazar',
      notification.body ?? '',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Order confirmations and order status updates',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_notification',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  static void _handleTap(Map<String, dynamic> data) {
    openedNotification.value = Map<String, dynamic>.from(data);
  }
}
