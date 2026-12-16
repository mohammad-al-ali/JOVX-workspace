import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/admin_notifications.dart';

/// [AdminNotificationsRepository] on `/api/v1/notifications`, `/devices` and
/// `/api/v1/admin/notification-*`.
final class ApiAdminNotificationsRepository
    implements AdminNotificationsRepository {
  ApiAdminNotificationsRepository(JovxApi api)
    : _client = api.notificationController;

  final NotificationControllerClient _client;

  @override
  Future<AdminInbox> inbox() => _call(() async {
    final view = await _client.inbox();
    return AdminInbox(
      unread: view.unread ?? 0,
      items: [
        for (final n in view.items ?? const <NotificationView>[])
          AdminNotice(
            id: n.id,
            kind: n.kind,
            title: n.title,
            body: n.body,
            read: n.read,
            createdAt: n.createdAt.toLocal(),
            actionType: n.actionType,
            actionValue: n.actionValue,
          ),
      ],
    );
  });

  @override
  Future<void> markRead(String id) =>
      _call(() => _client.read(notificationId: id));

  @override
  Future<void> markAllRead() => _call(() => _client.readAll());

  @override
  Future<void> registerDevice(String token, {required bool ios}) =>
      _call(
        () => _client.registerDevice(
          body: DeviceRequest(
            token: token,
            platform: ios ? DeviceRequestPlatform.ios : DeviceRequestPlatform.android,
          ),
        ),
      );

  @override
  Future<void> forgetDevice(String token) =>
      _call(() => _client.forgetDevice(body: DeviceRemoval(token: token)));

  @override
  Future<DeliveryStatistics> statistics() => _call(() async {
    final s = await _client.stats();
    return DeliveryStatistics(
      sent: s.sent ?? 0,
      pending: s.pending ?? 0,
      skipped: s.skipped ?? 0,
      failed: s.failed ?? 0,
      opened: s.events.opened,
      clicked: s.events.clicked,
      destinationOpened: s.events.destinationOpened,
    );
  });

  @override
  Future<List<KindSwitch>> switches() =>
      _call(() async => _switches(await _client.settings1()));

  @override
  Future<List<KindSwitch>> setSwitch(String kind, {required bool enabled}) =>
      _call(
        () async => _switches(
          await _client.updateSettings1(
            body: NotificationSettingsRequest(
              changes: [SettingChange(kind: kind, enabled: enabled)],
            ),
          ),
        ),
      );

  static List<KindSwitch> _switches(List<SettingView> rows) => [
    for (final row in rows)
      if ((row.kind ?? '').isNotEmpty)
        KindSwitch(
          kind: row.kind!,
          audience: SwitchAudience.parse(row.audience?.toJson()),
          enabled: row.enabled ?? true,
        ),
  ];

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw AdminNotificationsException(switch (failure) {
        _ when failure.isNetwork => AdminNotificationsFailure.network,
        _ when failure.isUnauthenticated => AdminNotificationsFailure.sessionEnded,
        _ when failure.isForbidden => AdminNotificationsFailure.forbidden,
        _ when failure.status == 400 => AdminNotificationsFailure.invalid,
        _ => AdminNotificationsFailure.unknown,
      });
    } on AdminNotificationsException {
      rethrow;
    } on Object {
      throw const AdminNotificationsException(AdminNotificationsFailure.unknown);
    }
  }
}
