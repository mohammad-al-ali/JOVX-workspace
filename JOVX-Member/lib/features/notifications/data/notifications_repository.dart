import 'dart:async';

import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/home_swr_cache.dart';
import '../../../core/storage/session_store.dart';
import '../domain/notification_models.dart';
import '../domain/notification_receipt.dart';
import '../../../core/localization/jovx_l10n.dart';

/// The mark the screens and the push router use on an inbox notification's id.
/// The API itself uses the bare id.
const _inboxPrefix = 'jovx:';

/// The account's notifications on the Spring API (`/notifications`, `/devices`): the
/// member's by default, the partner's with [partner] (the partner's own session and client).
class NotificationsRepository {
  final SessionStore sessions;
  final HomeSwrCache homeCache;
  final bool partner;
  final spring.JovxApi? _memberApi;

  NotificationsRepository({
    SessionStore? sessions,
    HomeSwrCache? homeCache,
    spring.JovxApi? memberApi,
    this.partner = false,
  })  : sessions = sessions ?? SessionStore(),
        homeCache = homeCache ?? HomeSwrCache(),
        _memberApi = memberApi;

  Future<JovxNotificationCount> unreadCount() async {
    final session = await _requireSession();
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

  /// How many notifications one request asks for (the server allows 100).
  static const pageSize = 30;

  /// The account's notifications, newest first, [limit] from [offset]; the
  /// notifications of any age, and the account's unread total. The weekly
  /// route stays for the counts [unreadCount] reads.
  Future<JovxNotificationsSnapshot> load({int offset = 0, int limit = pageSize}) async {
    final view = await _call(
      (client) => client.notificationController.inbox(offset: offset, limit: limit),
    );
    return JovxNotificationsSnapshot(
      unread: JovxNotificationCount(total: view.unread ?? 0, store: 0, support: 0, rewards: 0, jovx: 0),
      rows: (view.items ?? const <spring.NotificationView>[]).map(_item).toList(),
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

  Future<void> registerDevice({
    required String token,
    required String platform,
    String appVersion = '',
    String? locale,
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
            locale: locale ?? jovxL10n.localeName,
          ),
        ),
      );

  /// The language the server writes this account's notifications in from now on.
  Future<void> saveLanguage(String code) => _call(
        (client) => client.notificationController.saveLanguage(body: spring.LanguageRequest(language: code)),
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

  Future<StoredSession> _requireSession() async {
    final session = partner ? await sessions.readPartner() : await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }

  Future<T> _call<T>(Future<T> Function(spring.JovxApi client) request) async {
    await _requireSession();
    final spring.JovxApi client =
        _memberApi ?? appContainer.read(partner ? partnerJovxApiProvider : jovxApiProvider);
    try {
      return await request(client);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}

String _bareId(String id) => id.startsWith(_inboxPrefix) ? id.substring(_inboxPrefix.length) : id;

JovxNotificationItem _item(spring.NotificationView view) {
  final kind = view.kind.toLowerCase();
  return JovxNotificationItem(
      id: '$_inboxPrefix${view.id}',
      source: 'jovx',
      kind: kind,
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
      receipt: kind == 'sale_receipt' ? NotificationReceipt.fromData(view.data) : null,
    );
}

String notificationsErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
    case 'SESSION_REFRESH_FAILED':
      return jovxL10n.sessionSignInExpired;
    case 'INVALID_QUIET_HOURS':
      return jovxL10n.notificationsQuietHoursInvalid;
    case 'NOTIFICATION_INVALID':
    case 'NOTIFICATION_NOT_FOUND':
      return jovxL10n.notificationsGone;
    case 'NETWORK_TIMEOUT':
      return jovxL10n.errorSlowRefresh;
    case 'NETWORK_ERROR':
      return jovxL10n.errorServerUnreachable;
    default:
      return jovxL10n.notificationsLoadFailed;
  }
}
