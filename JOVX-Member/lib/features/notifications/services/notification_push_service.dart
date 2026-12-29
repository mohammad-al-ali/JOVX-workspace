import '../../../core/widgets/jovx_snack.dart';
import '../../partner_mode/presentation/partner_shell.dart';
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
import '../../partners/presentation/partner_details_screen.dart';
import '../../points_store/presentation/my_reservations_screen.dart';
import '../../savings/presentation/savings_screen.dart';
import '../../store/presentation/store_screen.dart';
import '../../support/data/support_repository.dart';
import '../../support/presentation/support_screen.dart';
import '../../partner_mode/data/partner_repository.dart';
import '../presentation/notifications_screen.dart';
import '../../partner_mode/presentation/partner_login_screen.dart';
import '../../partner_mode/services/partner_push_registration.dart';
import '../../partner_mode/services/partner_push_signal.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_payload.dart';
import '../domain/notification_models.dart';
import 'member_push_registrar.dart';
import '../../../core/localization/jovx_l10n.dart';

const bool jovxFirebaseEnabled = bool.fromEnvironment(
  'JOVX_FIREBASE_ENABLED',
  defaultValue: true,
);

AndroidNotificationChannel get _jovxImportantChannel => AndroidNotificationChannel(
  'jovx_important',
  jovxL10n.pushImportantChannelName,
  description: jovxL10n.pushImportantChannelDescription,
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

AndroidNotificationChannel get _jovxGeneralChannel => AndroidNotificationChannel(
  'jovx_general',
  jovxL10n.pushGeneralChannelName,
  description: jovxL10n.pushGeneralChannelDescription,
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
        final overlay = navigatorKey.currentState?.overlay;
        if (overlay != null) {
          showJovxMessage(
            overlay,
            body.isEmpty ? title : '$title\n$body',
            action: SnackBarAction(
              label: jovxL10n.commonOpen,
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

  /// Whether the phone lets this app show notifications: null when that cannot
  /// be asked (push is switched off, or unsupported on this platform).
  Future<bool?> notificationsAllowed() async {
    if (!jovxFirebaseEnabled || kIsWeb) return null;
    // [initialized] is left alone: it is [initialize]'s, and setting it here
    // would stop that from attaching the tap and foreground listeners.
    try {
      await Firebase.initializeApp();
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      return _authorized(settings.authorizationStatus);
    } catch (_) {
      return null;
    }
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

  /// A partner signed in here, not a member: a support answer is then the partner's own.
  bool _forPartner(Map<String, dynamic> data, JovxController controller) =>
      _isPartnerPayload(data) ||
      (controller.partnerLoggedIn && !controller.loggedIn && _isSupport(data));

  bool _isSupport(Map<String, dynamic> data) {
    final payload = normalizeNotificationPayload(data);
    return payload['action_type'] == 'support' || (payload['kind'] ?? '').toString().toLowerCase() == 'support_reply';
  }

  Future<void> _handlePartnerPayload(
    Map<String, dynamic> data,
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    PartnerPushSignal.bump();
    final support = _isSupport(data);
    final adminNotice=data['action_type']=='partner_notifications';
    BuildContext? context = navigatorKey.currentContext;
    for (var attempt = 0; context == null && attempt < 20; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      context = navigatorKey.currentContext;
    }
    if (context == null || !context.mounted) return;

    final repository = PartnerRepository();
    final session = await repository.sessions.readPartner();
    if (session == null) {
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(builder: (_) => PartnerLoginScreen(appController: controller)),
      );
      return;
    }

    unawaited(
      PartnerPushRegistration.instance.registerIfAuthorized(repository),
    );
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => support
            ? partnerSupportPage((normalizeNotificationPayload(data)['action_value'] ?? '').toString().trim())
            : adminNotice
                ? const NotificationsScreen(partner: true)
                : PartnerShell(appController: controller),
      ),
    );
  }

  Future<void> _handleOpened(
    RemoteMessage message,
    JovxController controller,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    if (_forPartner(message.data, controller)) {
      await _handlePartnerPayload(message.data, controller, navigatorKey);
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
    if (_forPartner(data, controller)) {
      await _handlePartnerPayload(data, controller, navigatorKey);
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

    if (notificationId.isEmpty) {
      incomingRevision.value++;
    } else {
      unawaited(_recordTapInBackground(notificationId, navigated));
    }
  }

  Future<void> _recordTapInBackground(
    String notificationId,
    bool navigated,
  ) async {
    try {
      await repository.markRead(notificationId).timeout(const Duration(seconds: 5));
    } catch (_) {}
    // Only now: a count asked before the read is stored still includes it.
    incomingRevision.value++;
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

/// Opens a member page inside the shell (bottom bar and the top bar's two
/// icons stay). Whatever page covers the shell on the root navigator is closed
/// first, as a tab request does; a cold start waits for the shell to mount.
Future<bool> _openShellPage(BuildContext context, Widget Function() page) async {
  Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
  await Future<void>.delayed(Duration.zero);
  return openJovxShellPage(page);
}

/// The partner's conversation with administration, or the list when the notice names none.
Widget partnerSupportPage(String ticketId) {
  final repository = SupportRepository.partner();
  return Directionality(
    textDirection: jovxTextDirection,
    child: ticketId.isEmpty
        ? SupportScreen(repository: repository)
        : SupportChatScreen(
            repository: repository,
            ticketId: ticketId,
            fallbackSubject: jovxL10n.commonCustomerService,
          ),
  );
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
      'delivery_status' => 'order',
      'reward_won' => 'prize',
      'support_reply' => 'support',
      _ when rewardNoticeKinds.contains(kind) => 'rewards',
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
    var shell = jovxAppShellKey.currentState;
    // The tab request waits for the shell; the profile goes through it.
    for (var attempt = 0; shell == null && attempt < 40; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      shell = jovxAppShellKey.currentState;
    }
    if (shell == null) return false;
    unawaited(shell.openProfile());
    return true;
  }

  // The "watch and earn" tab is hidden until rewarded video exists on Spring
  // (owner, 2026-12-14): its push actions open the app where it is, and no page.
  if (action == 'watch' ||
      action == 'watch_earn' ||
      action == 'rewarded' ||
      action == 'rewarded_watch') {
    return false;
  }

  if (action == 'partner') {
    final tabOpened = await _openShellTab(context, 1);
    if (value.isEmpty) return tabOpened;

    final cachedPartners = controller.catalog?.partners ?? const [];
    final cachedMatches = cachedPartners
        .where((e) => e.id == value || e.slug == value)
        .toList();
    if (cachedMatches.isNotEmpty && context.mounted) {
      unawaited(openJovxShellPage(
        () => PartnerDetailsScreen(
          controller: controller,
          partner: cachedMatches.first,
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
      await openJovxShellPage(
        () => PartnerDetailsScreen(
          controller: controller,
          partner: matches.first,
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
        unawaited(openJovxShellPage(
          () => PartnerDetailsScreen(
            controller: controller,
            partner: cachedMatches.first,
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
        await openJovxShellPage(
          () => PartnerDetailsScreen(
            controller: controller,
            partner: matches.first,
          ),
        );
      }());
      return tabOpened;
    }
    // No partner given: the same page as Home's "view all" under "biggest
    // discounts" (the old Offers page is retired, owner 2026-12-14).
    StoreScreen.requestBiggestDiscount();
    return _openShellTab(context, 2);
  }

  // The points store's notices open «حجوزاتي». Only the card holder has
  // reservations, so a visitor or a family account gets nothing.
  if (action == 'rewards') {
    if (!controller.loggedIn || controller.isFamilyAccount) return false;
    unawaited(_openShellPage(context, () => const MyReservationsScreen()));
    return true;
  }

  // The scratch and daily prizes pages are removed until they are rebuilt on
  // Spring (owner, 2026-12-14): their push action opens the app where it is.
  if (action == 'prize') return false;

  if (action == 'savings') {
    unawaited(_openShellPage(context, () => SavingsScreen(controller: controller)));
    return true;
  }

  if (action == 'support') {
    if (value.isNotEmpty) {
      unawaited(_openShellPage(
        context,
        () => SupportChatScreen(
          ticketId: value,
          fallbackSubject: jovxL10n.commonCustomerService,
        ),
      ));
    } else {
      unawaited(_openShellPage(context, () => const SupportScreen()));
    }
    return true;
  }

  // The Store lists the server's products and a product is bought at the
  // partner's sale point: the old product page (and its cart) is retired, and
  // its product codes are not the server's, so the Store itself opens.
  if (action == 'product') return _openShellTab(context, 2);

  // The old Store orders page is retired with its cart (owner, 2026-12-07), and
  // the grocery orders page with the grocery store (owner, 2026-12-14):
  // an order notification opens the app where it is, and no page.
  if (action == 'order' ||
      action == 'orders' ||
      action == 'grocery_order' ||
      action == 'grocery_orders') {
    return false;
  }

  return false;
}

