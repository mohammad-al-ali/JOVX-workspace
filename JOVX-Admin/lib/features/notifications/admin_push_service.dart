import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../core/config/admin_config.dart';
import '../../core/navigation/admin_destination.dart';
import '../../data/admin_repository.dart';

const AndroidNotificationChannel _adminImportantChannel = AndroidNotificationChannel(
  'jovx_important',
  'تنبيهات إدارة JOVX المهمة',
  description: 'الطلبات والتنبيهات التشغيلية المهمة',
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

const AndroidNotificationChannel _adminGeneralChannel = AndroidNotificationChannel(
  'jovx_general',
  'إشعارات JOVX Admin',
  description: 'التحديثات العامة للوحة الإدارة',
  importance: Importance.high,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

@pragma('vm:entry-point')
Future<void> jovxAdminFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class AdminPushService {
  AdminPushService._();
  static final AdminPushService instance = AdminPushService._();

  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  final ValueNotifier<int> incomingRevision = ValueNotifier<int>(0);
  final ValueNotifier<int> navigationRevision = ValueNotifier<int>(0);

  Map<String, dynamic>? _pendingTapPayload;

  AdminRepository? _repository;
  bool _initialized = false;
  Future<void>? _initializeFuture;
  bool _localReady = false;
  String _token = '';

  Future<void> initialize() async {
    if (_initialized) return;
    final pending = _initializeFuture;
    if (pending != null) {
      await pending;
      return;
    }

    final future = _initializeInternal();
    _initializeFuture = future;
    try {
      await future;
    } finally {
      _initializeFuture = null;
    }
  }

  Future<void> _initializeInternal() async {
    try {
      await Firebase.initializeApp();
      _initialized = true;
      await _initializeLocalNotifications();
      await FirebaseMessaging.instance.setAutoInitEnabled(true);
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        _token = token;
        unawaited(_registerTokenIfPossible());
      });
      FirebaseMessaging.onMessage.listen((message) {
        if (AdminRouteIntent.isRetiredDeliveryPayload(message.data)) return;
        incomingRevision.value++;
        unawaited(_showForeground(message));
      });
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _captureTapPayload(message.data);
      });
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _captureTapPayload(initial.data);
    } catch (error) {
      _initialized = false;
      if (kDebugMode) debugPrint('JOVX Admin Firebase unavailable: $error');
    }
  }

  Future<void> register(AdminRepository repository) async {
    _repository = repository;
    if (!_initialized) await initialize();
    if (!_initialized) return;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      _token = (await FirebaseMessaging.instance.getToken()) ?? '';
      await _registerTokenIfPossible();
    } catch (_) {}
  }

  Future<void> unregister() async {
    final repo = _repository;
    final token = _token;
    _repository = null;
    if (repo == null || token.isEmpty) return;
    try {
      await repo.unregisterPushDevice(token);
    } catch (_) {}
  }

  Future<void> _registerTokenIfPossible() async {
    final repo = _repository;
    final token = _token.trim();
    if (repo == null || token.length < 20) return;
    try {
      await repo.registerPushDevice(
        token,
        platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        appVersion: AdminConfig.appVersion,
        locale: 'ar',
        timezone: DateTime.now().timeZoneName,
      );
    } catch (_) {}
  }

  Future<void> _initializeLocalNotifications() async {
    if (_localReady) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_jovx'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _local.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final raw = response.payload;
        if (raw == null || raw.trim().isEmpty) {
          incomingRevision.value++;
          return;
        }
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            _captureTapPayload(Map<String, dynamic>.from(decoded));
            return;
          }
        } catch (_) {}
        incomingRevision.value++;
      },
    );
    final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_adminGeneralChannel);
    await android?.createNotificationChannel(_adminImportantChannel);
    _localReady = true;
    final launchDetails = await _local.getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchPayload != null &&
        launchPayload.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(launchPayload);
        if (decoded is Map) {
          _captureTapPayload(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }
  }


  void _captureTapPayload(Map<String, dynamic> data) {
    if (AdminRouteIntent.isRetiredDeliveryPayload(data)) return;
    _pendingTapPayload = Map<String, dynamic>.from(data);
    incomingRevision.value++;
    navigationRevision.value++;
  }

  Map<String, dynamic>? takePendingTapPayload() {
    final payload = _pendingTapPayload;
    _pendingTapPayload = null;
    return payload == null ? null : Map<String, dynamic>.from(payload);
  }

  Future<void> _showForeground(RemoteMessage message) async {
    if (!_localReady) await _initializeLocalNotifications();
    final data = message.data;
    final title = message.notification?.title ?? data['title']?.toString() ?? 'JOVX Admin';
    final body = message.notification?.body ?? data['body']?.toString() ?? '';
    final priority = (data['priority'] ?? '').toString().toLowerCase();
    final important = priority == 'high' || priority == 'critical' || data['kind'] == 'admin_new_order';
    final channel = important ? _adminImportantChannel : _adminGeneralChannel;
    try {
      await _local.show(
        id: (message.messageId ?? DateTime.now().microsecondsSinceEpoch.toString()).hashCode & 0x7fffffff,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            icon: 'ic_stat_jovx',
            largeIcon: const DrawableResourceAndroidBitmap('jovx_notification_large'),
            importance: important ? Importance.max : Importance.high,
            priority: important ? Priority.max : Priority.high,
            playSound: true,
            enableVibration: true,
            category: AndroidNotificationCategory.message,
          ),
        ),
        payload: jsonEncode(data),
      );
    } catch (_) {}
  }
}
