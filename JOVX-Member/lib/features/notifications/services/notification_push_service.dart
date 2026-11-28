import '../../../core/widgets/jovx_snack.dart';
import '../../partner_mode/presentation/partner_notifications_screen.dart';
import '../../partner_mode/presentation/partner_dashboard_screen.dart';
import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/config/jovx_config.dart';
import '../../../core/router/app_shell.dart';
import '../../offers/presentation/offers_screen.dart';
import '../../partners/presentation/partner_details_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../rewards/presentation/my_rewards_screen.dart';
import '../../savings/presentation/savings_screen.dart';
import '../../store/presentation/store_controller.dart';
import '../../store/presentation/store_product_screen.dart';
import '../../store/presentation/store_member_gate.dart';
import '../../grocery/presentation/grocery_orders_screen.dart';
import '../../store/presentation/my_orders_entry_screen.dart';
import '../../support/presentation/support_screen.dart';
import '../../partner_mode/data/partner_repository.dart';
import '../../partner_mode/presentation/partner_login_screen.dart';
import '../../partner_mode/presentation/partner_store_orders_screen.dart';
import '../../partner_mode/services/partner_push_registration.dart';
import '../../partner_mode/services/partner_push_signal.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_payload.dart';
import '../domain/notification_models.dart';
import 'member_push_registrar.dart';

const bool jovxFirebaseEnabled = bool.fromEnvironment(
  'JOVX_FIREBASE_ENABLED',
  defaultValue: true,
);

const AndroidNotificationChannel _jovxImportantChannel = AndroidNotificationChannel(
  'jovx_important',
  'إشعارات JOVX المهمة',
  description: 'الطلبات والجوائز والتنبيهات المهمة من JOVX',
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

const AndroidNotificationChannel _jovxGeneralChannel = AndroidNotificationChannel(
  'jovx_general',
  'إشعارات JOVX',
  description: 'العروض والتحديثات العامة من JOVX',
  importance: Importance.high,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

@pragma('vm:entry-point')
Future<void> jovxFirebaseBackgroundHandler(RemoteMessage message) async {
  if (!jovxFirebaseEnabled) return;
  await Firebase.initializeApp();
  // FCM notification messages are rendered by Android while the app is in
  // the background. Foreground messages are rendered locally by the service
  // below to avoid duplicates.
}

class _FirebasePushTokenSource implements PushTokenSource {
  const _FirebasePushTokenSource();

  @override
  Future<String?> getToken() => FirebaseMessaging.instance.getToken();

  @override
  Future<void> deleteToken() => FirebaseMessaging.instance.deleteToken();
}

class JovxNotificationPushService {
  JovxNotificationPushService._();

  static final JovxNotificationPushService instance = JovxNotificationPushService._();

  final NotificationsRepository repository = NotificationsRepository();
  final FlutterLocalNotificationsPlugin localNotifications = FlutterLocalNotificationsPlugin();
  final ValueNotifier<int> incomingRevision = ValueNotifier<int>(0);
  late final MemberPushRegistrar registrar = MemberPushRegistrar(
    tokens: const _FirebasePushTokenSource(),
    register: (token) => repository.registerDevice(
      token: token,
      platform: _platform,
      appVersion: JovxConfig.appVersion,
    ),
    unregister: (token) => repository.unregisterDevice(token: token),
    member: _signedInMember,
    onTokenDeleted: _restorePartnerPush,
  );

  bool initialized = false;
  bool localNotificationsInitialized = false;
  StreamSubscription<String>? tokenSubscription;
  StreamSubscription<RemoteMessage>? openedSubscription;
  StreamSubscription<RemoteMessage>? foregroundSubscription;
  VoidCallback? controllerListener;
  JovxController? attachedController;
  GlobalKey<NavigatorState>? attachedNavigatorKey;
  bool lastLoggedIn = false;
  String? lastMember;
  bool leftoverBindingChecked = false;
  AppLifecycleListener? lifecycleListener;
  RemoteMessage? pendingOpenedMessage;
  Map<String, dynamic>? pendingOpenedPayload;
  bool pendingDrainScheduled = false;
  BuildContext? appContext;

  bool get available => jovxFirebaseEnabled && initialized;

  Future<void> initialize({
    required JovxController controller,
    required GlobalKey<NavigatorState> navigatorKey,
    Map<String, dynamic>? initialOpenedPayload,
  }) async {
    if (!jovxFirebaseEnabled || initialized) return;
    try {
      await Firebase.initializeApp();

      // Mark the service ready as soon as Firebase itself is ready. Device
      // registration, local notification channels, and analytics must never
      // sit on the critical path between a tap and its destination.
      initialized = true;
      attachedController = controller;
      attachedNavigatorKey = navigatorKey;
      lastLoggedIn = controller.loggedIn;
      lastMember = _signedInMember();

      controllerListener = () {
        final loggedIn = controller.loggedIn;
        final member = _signedInMember();
        final memberChanged = member != null && member != lastMember;
        lastMember = member;
        if (loggedIn == lastLoggedIn) {
          // Another member replaced this one without a sign-out in between.
          if (loggedIn && memberChanged) {
            unawaited(registrar.ensureRegistered());
          }
          _releaseLeftoverBinding(controller);
          return;
        }
        lastLoggedIn = loggedIn;
        if (loggedIn) {
          PartnerPushRegistration.instance.detach();
          unawaited(requestPermissionAndRegister());
          final pendingMessage = pendingOpenedMessage;
          final pendingPayload = pendingOpenedPayload;
          pendingOpenedMessage = null;
          pendingOpenedPayload = null;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (pendingMessage != null) {
              unawaited(_handleOpened(pendingMessage, controller, navigatorKey));
            } else if (pendingPayload != null) {
              unawaited(_handlePayload(pendingPayload, controller, navigatorKey));
            }
          });
        } else {
          unawaited(registrar.release(memberSignedOut: true));
        }
      };
      controller.addListener(controllerListener!);
      controller.beforeMemberLogout = _releaseOnLogout;
      lifecycleListener = AppLifecycleListener(
        onResume: () => unawaited(_onResume(controller)),
      );
      _releaseLeftoverBinding(controller);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        appContext = navigatorKey.currentContext;
      });

      tokenSubscription = FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        if (token.trim().isEmpty) return;
        if (controller.loggedIn) {
          unawaited(registrar.ensureRegistered(refreshedToken: token));
          return;
        }
        unawaited(() async {
          try {
            await PartnerPushRegistration.instance.handleTokenRefresh(token);
          } catch (_) {}
        }());
      });

      openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        unawaited(_handleOpened(message, controller, navigatorKey));
      });

      foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
        incomingRevision.value++;
        if (_isPartnerPayload(message.data)) {
          PartnerPushSignal.bump();
        }
        unawaited(_showForegroundNotification(message, controller, navigatorKey));
      });

      // Deliver the launch destination before doing any token registration,
      // permission checks, or local-notification setup. This is the key to a
      // fast cold-start deep link.
      if (initialOpenedPayload != null) {
        final initialPayload = Map<String, dynamic>.from(initialOpenedPayload);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_handlePayload(initialPayload, controller, navigatorKey));
        });
      } else {
        unawaited(_captureFallbackInitialMessage(controller, navigatorKey));
      }

      // Everything below is maintenance work and runs off the navigation path.
      unawaited(_finishBackgroundInitialization(controller, navigatorKey));
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('JOVX notification init failed: $error\n$stack');
      }
      initialized = false;
    }
  }

  Future<void> _captureFallbackInitialMessage(
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    try {
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial == null) return;
      // If controller.boot is still restoring the local session, AppShell has
      // not mounted yet and can consume this seed as its very first tab. If it
      // has already mounted, _handleOpened below performs the normal switch.
      if (!_isPartnerPayload(initial.data)) {
        seedJovxShellTabFromNotificationPayload(
          Map<String, dynamic>.from(initial.data),
        );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_handleOpened(initial, controller, navigatorKey));
      });
    } catch (_) {}
  }

  Future<void> _finishBackgroundInitialization(
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    try {
      await Future.wait<void>([
        _initializeLocalNotifications(controller, navigatorKey),
        FirebaseMessaging.instance.setAutoInitEnabled(true),
        FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        ),
      ]);

      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      if (!controller.loggedIn) {
        if (_authorized(settings.authorizationStatus)) {
          unawaited(
            PartnerPushRegistration.instance.restoreIfPartnerSessionExists(),
          );
        }
        return;
      }
      if (_authorized(settings.authorizationStatus)) {
        unawaited(registrar.ensureRegistered());
      } else {
        unawaited(registrar.dropStaleToken());
        unawaited(requestPermissionAndRegister());
      }
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrint('JOVX notification background init failed: $error\n$stack');
      }
    }
  }

  Future<void> _initializeLocalNotifications(
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    if (localNotificationsInitialized) return;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_jovx'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final raw = response.payload;
        if (raw == null || raw.trim().isEmpty) return;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is! Map) return;
          final payload = Map<String, dynamic>.from(decoded);
          unawaited(_handlePayload(payload, controller, navigatorKey));
        } catch (_) {}
      },
    );

    final android = localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_jovxGeneralChannel);
    await android?.createNotificationChannel(_jovxImportantChannel);
    localNotificationsInitialized = true;

    final launchDetails = await localNotifications.getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchPayload != null &&
        launchPayload.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(launchPayload);
        if (decoded is Map) {
          final payload = Map<String, dynamic>.from(decoded);
          if (!_isPartnerPayload(payload)) {
            seedJovxShellTabFromNotificationPayload(payload);
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            unawaited(_handlePayload(payload, controller, navigatorKey));
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _showForegroundNotification(
    RemoteMessage message,
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    final context = navigatorKey.currentContext;
    if (context != null) appContext = context;

    final incomingKind = (message.data['kind'] ?? message.data['type'] ?? '').toString();
    final incomingCategory = (message.data['category'] ?? '').toString();
    if (controller.member?.isFamily == true &&
        (incomingKind == 'reward_won' || incomingCategory == 'prizes')) {
      return;
    }

    final title = message.notification?.title ??
        (message.data['title']?.toString().trim().isNotEmpty == true
            ? message.data['title'].toString()
            : 'JOVX');
    final body = message.notification?.body ?? message.data['body']?.toString() ?? '';

    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      // Firebase presentation options handle foreground display on Apple
      // platforms. Showing a second local notification would duplicate it.
      return;
    }

    if (!localNotificationsInitialized) {
      await _initializeLocalNotifications(controller, navigatorKey);
    }

    final important = isImportantNotificationPayload(message.data);
    final channel = important ? _jovxImportantChannel : _jovxGeneralChannel;
    final details = NotificationDetails(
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
        visibility: NotificationVisibility.private,
      ),
    );

    try {
      await localNotifications.show(
        id: _notificationId(message),
        title: title,
        body: body,
        notificationDetails: details,
        payload: jsonEncode(message.data),
      );
    } catch (_) {
      if (context != null && context.mounted) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (messenger != null) {
          showJovxMessage(
            messenger,
            body.isEmpty ? title : '$title\n$body',
            action: SnackBarAction(
              label: 'فتح',
              onPressed: () => unawaited(_handleOpened(message, controller, navigatorKey)),
            ),
          );
        }
      }
    }
  }

  int _notificationId(RemoteMessage message) {
    final raw = message.messageId ??
        normalizeNotificationPayload(message.data)['notification_id']?.toString() ??
        '${DateTime.now().microsecondsSinceEpoch}';
    return raw.hashCode & 0x7fffffff;
  }

  /// True when this phone is registered, false when permission was not granted,
  /// null when permission was granted but registration has not succeeded yet.
  Future<bool?> requestPermissionAndRegister() async {
    if (!jovxFirebaseEnabled) return false;
    if (!initialized) {
      try {
        await Firebase.initializeApp();
        initialized = true;
      } catch (_) {
        return false;
      }
    }
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      if (!_authorized(settings.authorizationStatus)) return false;
    } catch (_) {
      return null;
    }
    return await registrar.ensureRegistered() ? true : null;
  }

  String? _signedInMember() {
    final controller = attachedController;
    if (controller != null && !controller.loggedIn) return null;
    final sessions = controller?.sessions ?? repository.sessions;
    if (sessions.currentMember == null) return null;
    return '${sessions.memberIdentity}|${sessions.memberGeneration}';
  }

  Future<void> _releaseOnLogout() => registrar.release(
        memberSignedOut: attachedController?.loggedIn ?? false,
      );

  /// Once per start, after the stored session is known: a signed-out phone must
  /// not keep a token that an earlier run left bound to a member.
  void _releaseLeftoverBinding(JovxController controller) {
    if (leftoverBindingChecked || controller.initializing || controller.loggedIn) {
      return;
    }
    leftoverBindingChecked = true;
    unawaited(registrar.release(memberSignedOut: false));
  }

  Future<void> _onResume(JovxController controller) async {
    if (controller.initializing) return;
    try {
      await registrar.resume(
        signedOut: !controller.loggedIn,
        canRegister: () async {
          final settings = await FirebaseMessaging.instance.getNotificationSettings();
          return _authorized(settings.authorizationStatus);
        },
      );
    } catch (_) {
      // The next resume or start tries again.
    }
  }

  /// A partner signed in on this phone shares the token that was just deleted.
  void _restorePartnerPush() {
    if (attachedController?.loggedIn ?? false) return;
    unawaited(PartnerPushRegistration.instance.restoreIfPartnerSessionExists());
  }

  bool _isPartnerPayload(Map<String, dynamic> data) {
    final scope = (data['app_scope'] ?? '').toString().trim().toLowerCase();
    final kind = (data['kind'] ?? '').toString().trim().toLowerCase();
    final action =
        (data['action_type'] ?? '').toString().trim().toLowerCase();
    return scope == 'partner' ||
        kind == 'partner_new_order' || kind == 'partner_low_points' || action == 'partner_wallet' ||
        action == 'partner_orders';
  }

  Future<void> _handlePartnerPayload(
    Map<String, dynamic> data,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    PartnerPushSignal.bump();
    final adminNotice=data['action_type']=='partner_notifications';
    final walletNotice=data['kind']=='partner_low_points'||data['action_type']=='partner_wallet';
    final focusOrderId = (data['suborder_id'] ?? data['order_id'] ?? '').toString().trim();
    BuildContext? context = navigatorKey.currentContext;
    for (var attempt = 0; context == null && attempt < 20; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      context = navigatorKey.currentContext;
    }
    if (context == null || !context.mounted) return;

    final repository = PartnerRepository();
    final session = await repository.sessions.readPartner();
    if (session == null) {
      if (!walletNotice && !adminNotice) PartnerPushSignal.requestOrdersOpen(orderId: focusOrderId.isEmpty ? null : focusOrderId);
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(builder: (_) => const PartnerLoginScreen()),
      );
      return;
    }

    unawaited(
      PartnerPushRegistration.instance.registerIfAuthorized(repository),
    );
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => adminNotice ? const PartnerNotificationsScreen() : walletNotice ? PartnerDashboardScreen(repository:repository) : PartnerStoreOrdersScreen(repository: repository, focusOrderId: focusOrderId.isEmpty ? null : focusOrderId),
      ),
    );
  }

  Future<void> _handleOpened(
    RemoteMessage message,
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    if (_isPartnerPayload(message.data)) {
      await _handlePartnerPayload(message.data, navigatorKey);
      return;
    }
    if (!controller.loggedIn) {
      pendingOpenedMessage = message;
      return;
    }
    await _handlePayload(message.data, controller, navigatorKey);
  }

  void _schedulePendingDrain(
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) {
    if (pendingDrainScheduled || !controller.loggedIn) return;
    pendingDrainScheduled = true;
    unawaited(() async {
      try {
        for (var attempt = 0; attempt < 20; attempt++) {
          if (!controller.loggedIn) return;
          final context = navigatorKey.currentContext;
          final payload = pendingOpenedPayload;
          final message = pendingOpenedMessage;
          if (context != null && (payload != null || message != null)) {
            pendingOpenedPayload = null;
            pendingOpenedMessage = null;
            if (message != null) {
              await _handleOpened(message, controller, navigatorKey);
            } else if (payload != null) {
              await _handlePayload(payload, controller, navigatorKey);
            }
            return;
          }
          if (payload == null && message == null) return;
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      } finally {
        pendingDrainScheduled = false;
      }
    }());
  }

  Future<Map<String, dynamic>> _recoverDestinationPayload(
    Map<String, dynamic> original,
  ) async {
    final data = Map<String, dynamic>.from(original);
    final action = (data['action_type'] ?? '').toString().trim();
    if (action.isNotEmpty) return data;

    final rawId = (data['notification_id'] ?? '').toString().trim();
    final campaignId = (data['campaign_id'] ?? '').toString().trim();
    if (rawId.isEmpty && campaignId.isEmpty) return data;

    try {
      final snapshot = await repository.load();
      JovxNotificationItem? match;
      if (rawId.isNotEmpty) {
        final expected = rawId.startsWith('jovx:') ? rawId : 'jovx:$rawId';
        for (final item in snapshot.rows) {
          if (item.id == expected || item.id == rawId) {
            match = item;
            break;
          }
        }
      }
      if (match == null && campaignId.isNotEmpty) {
        for (final item in snapshot.rows) {
          if (item.campaignId == campaignId) {
            match = item;
            break;
          }
        }
      }
      if (match == null) return data;

      final recoveredAction = match.actionType.trim().isNotEmpty
          ? match.actionType.trim()
          : match.route.trim();
      if (recoveredAction.isNotEmpty) data['action_type'] = recoveredAction;
      if (match.actionValue.trim().isNotEmpty) {
        data['action_value'] = match.actionValue.trim();
      }
      if ((data['notification_id'] ?? '').toString().trim().isEmpty &&
          match.id.startsWith('jovx:')) {
        data['notification_id'] = match.id.substring(5);
      }
      if ((data['campaign_id'] ?? '').toString().trim().isEmpty &&
          match.campaignId.trim().isNotEmpty) {
        data['campaign_id'] = match.campaignId.trim();
      }
      if ((data['kind'] ?? '').toString().trim().isEmpty &&
          match.kind.trim().isNotEmpty) {
        data['kind'] = match.kind.trim();
      }
      if ((data['category'] ?? '').toString().trim().isEmpty &&
          match.category.trim().isNotEmpty) {
        data['category'] = match.category.trim();
      }
      if ((data['ticket_id'] ?? '').toString().trim().isEmpty &&
          match.ticketId.trim().isNotEmpty) {
        data['ticket_id'] = match.ticketId.trim();
      }
    } catch (_) {
      // Navigation recovery is best-effort. Never replace a missing route with Home.
    }
    return data;
  }

  Future<void> _handlePayload(
    Map<String, dynamic> rawData,
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    final data = normalizeNotificationPayload(rawData);
    if (_isPartnerPayload(data)) {
      await _handlePartnerPayload(data, navigatorKey);
      return;
    }
    if (!controller.loggedIn) {
      pendingOpenedPayload = Map<String, dynamic>.from(data);
      return;
    }

    final context = navigatorKey.currentContext;
    if (context == null) {
      pendingOpenedPayload = Map<String, dynamic>.from(data);
      _schedulePendingDrain(controller, navigatorKey);
      return;
    }
    appContext = context;

    // Most pushes already contain the destination. Recovery only performs a
    // network request when a malformed/legacy payload is actually missing it.
    final resolvedData = await _recoverDestinationPayload(data);
    final rawId = (resolvedData['notification_id'] ?? '').toString();
    final notificationId = rawId.isEmpty
        ? ''
        : (rawId.startsWith('jovx:') ? rawId : 'jovx:$rawId');

    // NAVIGATION FIRST. The user should see the requested destination before
    // read receipts, analytics, or push bookkeeping touch the network.
    final navigated = await openNotificationPayload(context, controller, resolvedData);
    incomingRevision.value++;

    if (notificationId.isNotEmpty) {
      unawaited(_recordTapInBackground(notificationId, navigated));
    }
  }

  Future<void> _recordTapInBackground(
    String notificationId,
    bool navigated,
  ) async {
    try {
      await repository.markRead(notificationId);
    } catch (_) {}
    try {
      await repository.track(notificationId: notificationId, eventType: 'opened');
    } catch (_) {}
    try {
      await repository.track(notificationId: notificationId, eventType: 'clicked');
    } catch (_) {}
    if (!navigated) return;
    try {
      await repository.track(
        notificationId: notificationId,
        eventType: 'destination_opened',
      );
    } catch (_) {}
  }

  bool _authorized(AuthorizationStatus status) {
    return status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
  }

  String get _platform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.macOS:
        return 'macos';
      default:
        return 'android';
    }
  }

  Future<void> dispose() async {
    await tokenSubscription?.cancel();
    await openedSubscription?.cancel();
    await foregroundSubscription?.cancel();
    tokenSubscription = null;
    openedSubscription = null;
    foregroundSubscription = null;
    if (controllerListener != null) {
      attachedController?.removeListener(controllerListener!);
    }
    controllerListener = null;
    if (attachedController?.beforeMemberLogout == _releaseOnLogout) {
      attachedController?.beforeMemberLogout = null;
    }
    lifecycleListener?.dispose();
    lifecycleListener = null;
    registrar.dispose();
    attachedController = null;
    attachedNavigatorKey = null;
  }
}

Future<bool> _openShellTab(BuildContext context, int tabIndex) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  navigator.popUntil((route) => route.isFirst);
  await Future<void>.delayed(Duration.zero);
  return requestJovxShellTab(tabIndex);
}

Future<bool> openNotificationPayload(
  BuildContext context,
  JovxController controller,
  Map<String, dynamic> rawPayload,
) async {
  final payload = normalizeNotificationPayload(rawPayload);
  final kind = (payload['kind'] ?? payload['type'] ?? '').toString().trim().toLowerCase();
  var action = (payload['action_type'] ?? '').toString().trim().toLowerCase();
  if (action.isEmpty) {
    action = switch (kind) {
      'order_status' => 'order',
      'delivery_status' => (payload['source_type'] ?? '').toString() == 'grocery' ? 'grocery_orders' : 'order',
      'reward_won' => 'prize',
      'support_reply' => 'support',
      _ => '',
    };
  }
  var value = (payload['action_value'] ?? '').toString().trim();
  if (value.isEmpty && action == 'support') {
    value = (payload['ticket_id'] ?? '').toString().trim();
  }

  if (action.isEmpty || action == 'none') return false;

  if (action == 'home' || action == 'main') {
    return _openShellTab(context, 0);
  }

  if (action == 'partners') {
    return _openShellTab(context, 1);
  }

  if (action == 'store') {
    return _openShellTab(context, 2);
  }

  if (action == 'membership' || action == 'card') {
    return _openShellTab(context, 3);
  }

  if (action == 'profile' || action == 'account') {
    await _openShellTab(context, 0);
    if (!context.mounted) return false;
    unawaited(Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(controller: controller)),
    ));
    return true;
  }

  if (action == 'watch' ||
      action == 'watch_earn' ||
      action == 'rewarded' ||
      action == 'rewarded_watch') {
    return _openShellTab(context, 4);
  }

  if (action == 'partner') {
    final tabOpened = await _openShellTab(context, 1);
    if (value.isEmpty) return tabOpened;

    final cachedPartners = controller.catalog?.partners ?? const [];
    final cachedMatches = cachedPartners
        .where((e) => e.id == value || e.slug == value)
        .toList();
    if (cachedMatches.isNotEmpty && context.mounted) {
      unawaited(Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => PartnerDetailsScreen(
            controller: controller,
            partner: cachedMatches.first,
          ),
        ),
      ));
      return true;
    }

    // The correct tab is already visible. Resolve a cache miss in the
    // background and open details when the catalog arrives.
    unawaited(() async {
      await controller.loadCatalog();
      if (!context.mounted || jovxAppShellKey.currentState?.currentIndex != 1) return;
      final partners = controller.catalog?.partners ?? const [];
      final matches = partners
          .where((e) => e.id == value || e.slug == value)
          .toList();
      if (matches.isEmpty) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => PartnerDetailsScreen(
            controller: controller,
            partner: matches.first,
          ),
        ),
      );
    }());
    return tabOpened;
  }

  if (action == 'offer' || action == 'offers') {
    if (value.isNotEmpty) {
      final tabOpened = await _openShellTab(context, 1);
      final cachedPartners = controller.catalog?.partners ?? const [];
      final cachedMatches = cachedPartners
          .where((e) => e.id == value || e.slug == value)
          .toList();
      if (cachedMatches.isNotEmpty && context.mounted) {
        unawaited(Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => PartnerDetailsScreen(
              controller: controller,
              partner: cachedMatches.first,
            ),
          ),
        ));
        return true;
      }
      unawaited(() async {
        await controller.loadCatalog();
        if (!context.mounted) return;
        final partners = controller.catalog?.partners ?? const [];
        final matches = partners
            .where((e) => e.id == value || e.slug == value)
            .toList();
        if (matches.isEmpty) return;
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => PartnerDetailsScreen(
              controller: controller,
              partner: matches.first,
            ),
          ),
        );
      }());
      return tabOpened;
    }
    unawaited(Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => OffersScreen(controller: controller)),
    ));
    return true;
  }

  if (action == 'prize' || action == 'rewards') {
    if (!controller.loggedIn) {
      await requireStoreMemberLogin(context, controller);
      return true;
    }
    if (controller.member?.isFamily == true) return false;
    unawaited(Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const MyRewardsScreen()),
    ));
    return true;
  }

  if (action == 'savings') {
    unawaited(Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => SavingsScreen(controller: controller)),
    ));
    return true;
  }

  if (action == 'support') {
    if (value.isNotEmpty) {
      unawaited(Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => SupportChatScreen(
            ticketId: value,
            fallbackSubject: 'خدمة العملاء',
          ),
        ),
      ));
    } else {
      unawaited(Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const SupportScreen()),
      ));
    }
    return true;
  }

  if (action == 'product') {
    if (value.isEmpty) return _openShellTab(context, 2);
    final store = JovxStoreController.shared(app: controller);
    // Start loading immediately but do not block navigation. The product
    // screen renders a compact loader until the catalog is ready.
    final initializeFuture = store.initialize();
    unawaited(initializeFuture);
    unawaited(Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StoreProductScreen(
          store: store,
          productCode: value,
          onRequireLogin: () => requireStoreMemberLogin(context, controller),
        ),
      ),
    ));
    return true;
  }

  if (action == 'grocery_order' || action == 'grocery_orders') {
    if (!controller.loggedIn) {
      await requireStoreMemberLogin(context, controller);
      return true;
    }
    unawaited(Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const GroceryOrdersScreen()),
    ));
    return true;
  }

  if (action == 'order' || action == 'orders') {
    if (!controller.loggedIn) {
      await requireStoreMemberLogin(context, controller);
      return true;
    }
    final store = JovxStoreController.shared(app: controller);
    // StoreOrdersScreen already loads orders in initState. Let catalog/local
    // store initialization proceed concurrently instead of serially delaying
    // the route transition.
    final initializeFuture = store.initialize();
    unawaited(initializeFuture);
    unawaited(Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => MyOrdersEntryScreen(
          controller: store.app,
          initialOrderId: value.isEmpty ? null : value,
        ),
      ),
    ));
    return true;
  }

  return false;
}

