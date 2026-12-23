import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/notifications/data/notifications_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_models.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_screen.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_strings.dart';

JovxNotificationItem _item(String id, String title, {bool unread = true}) => JovxNotificationItem(
  id: 'jovx:$id',
  source: 'jovx',
  kind: 'message',
  category: 'jovx',
  title: title,
  body: 'نص $title',
  imageUrl: '',
  createdAt: DateTime(2026, 12, 20),
  readAt: null,
  unread: unread,
  route: '',
  actionType: '',
  actionValue: '',
  priority: 'normal',
  campaignId: '',
  ticketId: '',
  subject: '',
  productCode: '',
  productName: '',
  receipt: null,
);

class _FakeNotifications extends NotificationsRepository {
  _FakeNotifications({List<JovxNotificationItem>? rows}) : rows = rows ?? [_item('1', 'رسالة الإدارة')], super(partner: true);

  final List<JovxNotificationItem> rows;
  Object? failLoad;
  final read = <String>[];
  var readAll = 0;
  final registered = <(String, String, String)>[];
  final removed = <String>[];

  int get unread => rows.where((r) => r.unread).length;

  @override
  Future<JovxNotificationsSnapshot> load({int offset = 0, int limit = NotificationsRepository.pageSize}) async {
    final e = failLoad;
    if (e != null) throw e;
    return JovxNotificationsSnapshot(
      unread: JovxNotificationCount(total: unread, store: 0, support: 0, rewards: 0, jovx: 0),
      rows: rows.skip(offset).take(limit).toList(),
    );
  }

  @override
  Future<JovxNotificationCount?> markRead(String notificationId) async {
    read.add(notificationId);
    final i = rows.indexWhere((r) => r.id == notificationId);
    rows[i] = _item(notificationId.substring(5), rows[i].title, unread: false);
    return JovxNotificationCount(total: unread, store: 0, support: 0, rewards: 0, jovx: 0);
  }

  @override
  Future<JovxNotificationCount> markAllRead() async {
    readAll++;
    for (var i = 0; i < rows.length; i++) {
      rows[i] = _item(rows[i].id.substring(5), rows[i].title, unread: false);
    }
    return const JovxNotificationCount(total: 0, store: 0, support: 0, rewards: 0, jovx: 0);
  }

  final tracked = <String>[];

  @override
  Future<void> track({
    required String notificationId,
    required String eventType,
    Map<String, dynamic> metadata = const {},
  }) async => tracked.add('$notificationId:$eventType');

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    String appVersion = '',
    String locale = 'ar',
  }) async => registered.add((token, platform, appVersion));

  @override
  Future<void> unregisterDevice({required String token}) async => removed.add(token);
}

void main() {
  Future<void> open(WidgetTester tester, _FakeNotifications repo, {ValueChanged<int>? onUnread}) async {
    await tester.binding.setSurfaceSize(const Size(390, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: NotificationsScreen(key: ObjectKey(repo), partner: true, repository: repo, onUnread: onUnread)));
    await tester.pumpAndSettle();
  }

  testWidgets('lists the partner inbox from the server and reports the unread total', (tester) async {
    int? unread;
    await open(tester, _FakeNotifications(rows: [_item('1', 'أ'), _item('2', 'ب', unread: false)]), onUnread: (n) => unread = n);
    expect(find.text('أ'), findsOneWidget);
    expect(find.text('ب'), findsOneWidget);
    expect(unread, 1);
  });

  testWidgets('opening a notification shows it and marks it read', (tester) async {
    final repo = _FakeNotifications();
    int? unread;
    await open(tester, repo, onUnread: (n) => unread = n);
    await tester.tap(find.byKey(const ValueKey('jovx:1')));
    await tester.pumpAndSettle();
    expect(find.text('نص رسالة الإدارة'), findsWidgets);
    expect(repo.read, ['jovx:1']);
    expect(unread, 0);
    expect(find.byKey(const Key('notifications-read-all')), findsNothing, reason: 'nothing left unread');
  });

  testWidgets('mark all read', (tester) async {
    final repo = _FakeNotifications(rows: [_item('1', 'أ'), _item('2', 'ب')]);
    await open(tester, repo);
    await tester.tap(find.byKey(const Key('notifications-read-all')));
    await tester.pumpAndSettle();
    expect(repo.readAll, 1);
    expect(find.text(JovxNotificationsStrings.readAll), findsNothing, reason: 'nothing left unread');
  });

  testWidgets('an empty inbox says so; a failure offers a retry in Arabic', (tester) async {
    await open(tester, _FakeNotifications(rows: []));
    expect(find.text(JovxNotificationsStrings.empty), findsOneWidget);

    final failing = _FakeNotifications()..failLoad = JovxApiException('NETWORK_ERROR');
    await open(tester, failing);
    expect(find.text(notificationsErrorText(JovxApiException('NETWORK_ERROR'))), findsOneWidget);
    failing.failLoad = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('رسالة الإدارة'), findsOneWidget);
  });

  test('the partner\'s push token is registered and removed on the Spring API', () async {
    final notifications = _FakeNotifications();
    final repo = PartnerRepository(notifications: notifications);
    await repo.registerPushDevice(token: 't1', platform: 'android', appVersion: '1.0');
    await repo.unregisterPushDevice(token: 't1');
    expect(notifications.registered, [('t1', 'android', '1.0')]);
    expect(notifications.removed, ['t1']);
  });
}
