import 'dart:async';

import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/home_swr_cache.dart';
import '../../../core/storage/session_store.dart';
import '../domain/notification_models.dart';

class NotificationsRepository {
  final JovxApi api;
  final SessionStore sessions;
  final HomeSwrCache homeCache;

  NotificationsRepository({
    JovxApi? api,
    SessionStore? sessions,
    HomeSwrCache? homeCache,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        homeCache = homeCache ?? HomeSwrCache();

  Future<JovxNotificationCount> unreadCount() async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.memberNotifications,
      method: 'GET',
      session: session,
      query: const {'mode': 'count'},
    );
    final unread = Map<String, dynamic>.from(data['unread'] as Map? ?? const {});
    unawaited(homeCache.write('notification_count', unread, session: session));
    return JovxNotificationCount.fromJson(unread);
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

  Future<JovxNotificationsSnapshot> load({int weekOffset = 0, String? beforeDate, String? beforeId}) async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.memberNotifications,
      method: 'GET',
      session: session,
      query: {'week_offset': '$weekOffset',
        if (beforeDate != null && beforeId != null) ...{
          'before_date': beforeDate, 'before_id': beforeId,
        }},
    );
    final unread = Map<String, dynamic>.from(data['unread'] as Map? ?? const {});
    unawaited(homeCache.write('notification_count', unread, session: session));
    return JovxNotificationsSnapshot.fromJson(data);
  }

  Future<JovxNotificationCount> markRead(String notificationId) async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.memberNotifications,
      session: session,
      body: {'action': 'mark_read', 'notification_id': notificationId},
    );
    final unread = Map<String, dynamic>.from(data['unread'] as Map? ?? const {});
    unawaited(homeCache.write('notification_count', unread, session: session));
    return JovxNotificationCount.fromJson(unread);
  }

  Future<JovxNotificationCount> markAllRead() async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.memberNotifications,
      session: session,
      body: const {'action': 'mark_all_read'},
    );
    final unread = Map<String, dynamic>.from(data['unread'] as Map? ?? const {});
    unawaited(homeCache.write('notification_count', unread, session: session));
    return JovxNotificationCount.fromJson(unread);
  }

  Future<JovxNotificationPreferences> savePreferences(
    JovxNotificationPreferences preferences,
  ) async {
    final session = await _requireMember();
    final data = await api.function(
      JovxEndpoints.memberNotifications,
      session: session,
      body: {'action': 'update_preferences', ...preferences.toJson()},
    );
    return JovxNotificationPreferences.fromJson(
      Map<String, dynamic>.from(data['preferences'] as Map? ?? const {}),
    );
  }

  Future<void> registerDevice({
    required String token,
    required String platform,
    String appVersion = '',
    String locale = 'ar',
  }) async {
    final session = await _requireMember();
    await api.function(
      JovxEndpoints.memberNotifications,
      session: session,
      body: {
        'action': 'register_device',
        'token': token,
        'platform': platform,
        'app_version': appVersion,
        'locale': locale,
      },
    );
  }

  Future<void> unregisterDevice({required String token}) async {
    if (token.trim().isEmpty) return;
    final session = await _requireMember();
    await api.function(
      JovxEndpoints.memberNotifications,
      session: session,
      body: {'action': 'unregister_device', 'token': token},
    );
  }

  Future<void> track({
    required String notificationId,
    required String eventType,
    Map<String, dynamic> metadata = const {},
  }) async {
    if (!notificationId.startsWith('jovx:')) return;
    final session = await _requireMember();
    await api.function(
      JovxEndpoints.memberNotifications,
      session: session,
      body: {
        'action': 'track_event',
        'notification_id': notificationId.substring(5),
        'event_type': eventType,
        'metadata': metadata,
      },
    );
  }

  Future<StoredSession> _requireMember() async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }
}

String notificationsErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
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
