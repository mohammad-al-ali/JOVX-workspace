import 'dart:async';

import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/home_swr_cache.dart';
import '../../../core/storage/member_session_identity.dart';
import '../../../core/storage/session_store.dart';
import '../domain/notification_models.dart';

/// The mark the screens and the push router use on an inbox notification's id.
/// The API itself uses the bare id.
const _inboxPrefix = 'jovx:';

/// The member's notifications on the Spring API (`/notifications`, `/devices`).
class NotificationsRepository {
  final SessionStore sessions;
  final HomeSwrCache homeCache;
  final spring.JovxApi? _memberApi;

  NotificationsRepository({
    SessionStore? sessions,
    HomeSwrCache? homeCache,
    spring.JovxApi? memberApi,
  })  : sessions = sessions ?? SessionStore(),
        homeCache = homeCache ?? HomeSwrCache(),
        _memberApi = memberApi;

  Future<JovxNotificationCount> unreadCount() async {
    final session = await _requireMember();
    final week = await _call((client) => client.notificationController.weeklyInbox(limit: 1));
    return _remember(week.unread, session);
  }

  Future<JovxNotificationCount?> unreadCountCached() async {
    final session = await sessions.readMember();
    if (session == null) return null;
    final data = await homeCache.read(
      'notification_count',
      session: session,
      retention: const Duration(days: 1),
    );
    if (data is! Map) return null;
    try {
      return JovxNotificationCount.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {
      return null;
    }
  }

  /// One week of the inbox, Saturday to Friday. [beforeDate] and [beforeId] are
  /// the previous page's cursor, passed back exactly as received.
  Future<JovxNotificationsSnapshot> load({int weekOffset = 0, String? beforeDate, String? beforeId}) async {
    final session = await _requireMember();
    Future<spring.WeeklyInboxView> week({String? createdAt, String? id}) => _call(
          (client) => client.notificationController.weeklyInbox(
            weekOffset: weekOffset,
            beforeCreatedAt: createdAt,
            beforeId: id,
          ),
        );
    // The push settings are the card holder's (`/notifications/settings` refuses a
    // family account): a family account's inbox shows the defaults, unsaved.
    final Future<spring.PushSettingsBody>? settings = isFamilyMemberSession(session)
        ? null
        : _call((client) => client.notificationController.readPushSettings())
            // Counted from the request, so waiting for the page never adds to it.
            .timeout(const Duration(seconds: 5));
    // Observed below; this keeps an early settings failure from going unhandled.
    settings?.ignore();

    spring.WeeklyInboxView page;
    final paging = beforeDate != null && beforeId != null;
    try {
      page = await week(createdAt: paging ? beforeDate : null, id: paging ? beforeId : null);
    } on JovxApiException catch (error) {
      // The week changed under the cursor: start the new week from its top.
      if (!paging || error.code != 'INVALID_CURSOR') rethrow;
      page = await week();
    }
    JovxNotificationPreferences? preferences;
    if (settings == null) {
      preferences = JovxNotificationPreferences.fromJson(const {});
    } else {
      try {
        preferences = _preferences(await settings);
      } catch (_) {
        // The inbox does not wait for, or fail with, its settings.
      }
    }
    return JovxNotificationsSnapshot(
      unread: _remember(page.unread, session),
      preferences: preferences,
      rows: page.items.map(_item).toList(),
      hasMore: page.hasMore,
      nextBeforeDate: page.nextBeforeCreatedAt,
      nextBeforeId: page.nextBeforeId,
    );
  }

  /// Marks one notification read. Returns the new unread counts, or null when
  /// they cannot be fetched now: the notification is read either way.
  Future<JovxNotificationCount?> markRead(String notificationId) async {
    await _call(
      (client) => client.notificationController.read(notificationId: _bareId(notificationId)),
    );
    try {
      return await unreadCount().timeout(const Duration(seconds: 5));
    } catch (_) {
      return null;
    }
  }

  Future<JovxNotificationCount> markAllRead() async {
    await _call((client) => client.notificationController.readAll());
    return unreadCount();
  }

  Future<JovxNotificationPreferences> savePreferences(
    JovxNotificationPreferences preferences,
  ) async =>
      _preferences(
        await _call(
          (client) => client.notificationController.savePushSettings(
            body: spring.PushSettingsBody(
              offers: preferences.offers,
              partners: preferences.partners,
              prizes: preferences.prizes,
              store: preferences.store,
              savings: preferences.savings,
              orders: preferences.orders,
              support: preferences.support,
              quietHours: spring.QuietHoursBody(
                enabled: preferences.quietHoursEnabled,
                start: preferences.quietStart,
                end: preferences.quietEnd,
              ),
            ),
          ),
        ),
      );

  Future<void> registerDevice({
    required String token,
    required String platform,
    String appVersion = '',
    String locale = 'ar',
  }) =>
      _call(
        (client) => client.notificationController.registerDevice(
          body: spring.DeviceRequest(
            token: token,
            platform: switch (platform) {
              'ios' || 'macos' => spring.DeviceRequestPlatform.ios,
              'web' => spring.DeviceRequestPlatform.web,
              _ => spring.DeviceRequestPlatform.android,
            },
            appVersion: appVersion.isEmpty ? null : appVersion,
            locale: locale,
          ),
        ),
      );

  Future<void> unregisterDevice({required String token}) async {
    if (token.trim().isEmpty) return;
    await _call(
      (client) => client.notificationController.forgetDevice(body: spring.DeviceRemoval(token: token)),
    );
  }

  Future<void> track({
    required String notificationId,
    required String eventType,
    Map<String, dynamic> metadata = const {},
  }) async {
    if (!notificationId.startsWith(_inboxPrefix)) return;
    final type = switch (eventType) {
      'opened' => spring.EventRequestEventType.opened,
      'clicked' => spring.EventRequestEventType.clicked,
      'destination_opened' => spring.EventRequestEventType.destinationOpened,
      _ => null,
    };
    if (type == null) return;
    await _call(
      (client) => client.notificationController.event(
        notificationId: _bareId(notificationId),
        body: spring.EventRequest(
          eventType: type,
          metadata: metadata.isEmpty ? null : Map<String, Object?>.from(metadata),
        ),
      ),
    );
  }

  JovxNotificationCount _remember(spring.UnreadSummaryView unread, StoredSession session) {
    final json = <String, dynamic>{
      'total': unread.total,
      'support': unread.support,
      'store': unread.store,
      'rewards': unread.rewards,
      'jovx': unread.jovx,
    };
    unawaited(homeCache.write('notification_count', json, session: session));
    return JovxNotificationCount.fromJson(json);
  }

  Future<StoredSession> _requireMember() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }

  Future<T> _call<T>(Future<T> Function(spring.JovxApi client) request) async {
    await _requireMember();
    final spring.JovxApi client = _memberApi ?? appContainer.read(jovxApiProvider);
    try {
      return await request(client);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}

String _bareId(String id) => id.startsWith(_inboxPrefix) ? id.substring(_inboxPrefix.length) : id;

JovxNotificationItem _item(spring.NotificationView view) => JovxNotificationItem(
      id: '$_inboxPrefix${view.id}',
      source: 'jovx',
      kind: view.kind.toLowerCase(),
      category: view.category.toJson().toLowerCase(),
      title: view.title,
      body: view.body,
      imageUrl: '',
      createdAt: view.createdAt.toLocal(),
      readAt: null,
      unread: !view.read,
      route: view.actionType,
      actionType: view.actionType,
      actionValue: view.actionValue,
      priority: view.priority.toJson().toLowerCase(),
      campaignId: '',
      ticketId: view.data['ticketId'] ?? '',
      subject: '',
      productCode: '',
      productName: '',
    );

/// Membership and account pushes are always on: the server stores no switch for them.
JovxNotificationPreferences _preferences(spring.PushSettingsBody body) => JovxNotificationPreferences(
      offers: body.offers,
      partners: body.partners,
      prizes: body.prizes,
      store: body.store,
      membership: true,
      savings: body.savings,
      support: body.support,
      account: true,
      orders: body.orders,
      quietHoursEnabled: body.quietHours.enabled,
      quietStart: body.quietHours.start,
      quietEnd: body.quietHours.end,
    );

String notificationsErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
    case 'INVALID_QUIET_HOURS':
      return 'اختر فترة هدوء لا تتجاوز 16 ساعة، وببداية تختلف عن النهاية.';
    case 'NOTIFICATION_INVALID':
    case 'NOTIFICATION_NOT_FOUND':
      return 'هذا الإشعار لم يعد متاحاً.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول التحديث مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.';
    default:
      return 'تعذر تحميل الإشعارات حالياً.';
  }
}
