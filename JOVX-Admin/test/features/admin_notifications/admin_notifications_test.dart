import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/data/api_admin_notifications_repository.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/domain/admin_notifications.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_inbox_screen.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_notification_bell.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_notifications_controllers.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/delivery_stats_screen.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/kind_switches_screen.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Server implements HttpClientAdapter {
  ResponseBody Function(RequestOptions request) respond = (_) => _json(200, {});
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

class _Tokens implements TokenStore {
  AuthTokens? tokens = const AuthTokens(
    accessToken: 'access',
    refreshToken: 'refresh',
  );
  @override
  Future<AuthTokens?> read() async => tokens;
  @override
  Future<void> write(AuthTokens value) async => tokens = value;
  @override
  Future<void> clear() async => tokens = null;
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

AdminNotice _notice(String id, {bool read = false}) => AdminNotice(
  id: id,
  kind: 'ADMIN_SUPPORT_MESSAGE',
  title: 'رسالة دعم جديدة',
  body: 'سؤال عن البطاقة',
  read: read,
  createdAt: DateTime(2026, 12, 16),
  actionType: 'support_waiting',
  actionValue: 'ticket-$id',
);

class _Fake implements AdminNotificationsRepository {
  AdminInbox inboxValue = AdminInbox(unread: 2, items: [_notice('a'), _notice('b')]);
  Object? markFails;
  Object? switchFails;
  final read = <String>[];
  int readAllCalls = 0;
  int inboxCalls = 0;
  final registered = <String>[];
  final forgotten = <String>[];
  List<KindSwitch> switchValues = const [
    KindSwitch(kind: 'SALE_RECEIPT', audience: SwitchAudience.member, enabled: true),
    KindSwitch(kind: 'ADMIN_SUPPORT_MESSAGE', audience: SwitchAudience.admin, enabled: true),
  ];

  @override
  Future<AdminInbox> inbox() async {
    inboxCalls++;
    return inboxValue;
  }

  @override
  Future<void> markRead(String id) async {
    if (markFails != null) throw markFails!;
    read.add(id);
  }

  @override
  Future<void> markAllRead() async => readAllCalls++;

  @override
  Future<void> registerDevice(String token, {required bool ios}) async =>
      registered.add('$token|$ios');

  @override
  Future<void> forgetDevice(String token) async => forgotten.add(token);

  @override
  Future<DeliveryStatistics> statistics() async => const DeliveryStatistics(
    sent: 10, pending: 1, skipped: 2, failed: 3, opened: 4, clicked: 5, destinationOpened: 6,
  );

  @override
  Future<List<KindSwitch>> switches() async => switchValues;

  @override
  Future<List<KindSwitch>> setSwitch(String kind, {required bool enabled}) async {
    if (switchFails != null) throw switchFails!;
    return [
      for (final s in switchValues) s.kind == kind ? s.withEnabled(enabled) : s,
    ];
  }
}

Widget _host(Widget child) => MaterialApp(home: child);

void main() {
  group('ApiAdminNotificationsRepository', () {
    late _Server server;
    late ApiAdminNotificationsRepository repository;

    setUp(() {
      server = _Server();
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())
        ..httpClientAdapter = server;
      repository = ApiAdminNotificationsRepository(JovxApi(dio));
    });

    test('reads the inbox with its unread count and the destination of each notice', () async {
      server.respond = (_) => _json(200, {
        'unread': 1,
        'items': [
          {
            'id': 'n1',
            'kind': 'ADMIN_PARTNER_PENDING',
            'title': 'شريك جديد بانتظار التفعيل',
            'body': 'مطعم أحمد',
            'data': {'partnerId': 'p1'},
            'createdAt': '2026-12-16T10:00:00Z',
            'read': false,
            'category': 'STORE',
            'actionType': 'partners',
            'actionValue': 'p1',
            'priority': 'NORMAL',
          },
        ],
      });
      final inbox = await repository.inbox();
      expect(inbox.unread, 1);
      final n = inbox.items.single;
      expect((n.id, n.kind, n.actionType, n.actionValue, n.read), ('n1', 'ADMIN_PARTNER_PENDING', 'partners', 'p1', false));
      expect(n.tapPayload['action_type'], 'partners');
      expect(server.requests.single.uri.path, '/api/v1/notifications');
    });

    test('marks one and all as read', () async {
      server.respond = (_) => _json(204, null);
      await repository.markRead('n1');
      await repository.markAllRead();
      expect(server.requests.map((r) => '${r.method} ${r.uri.path}'), [
        'POST /api/v1/notifications/n1/read',
        'POST /api/v1/notifications/read-all',
      ]);
    });

    test('registers and forgets this phone on the Spring device endpoints', () async {
      server.respond = (_) => _json(204, null);
      await repository.registerDevice('t' * 30, ios: false);
      await repository.forgetDevice('t' * 30);
      expect(server.requests[0].uri.path, '/api/v1/devices/token');
      expect(server.requests[0].data, {'token': 't' * 30, 'platform': 'ANDROID'});
      expect(server.requests[1].uri.path, '/api/v1/devices/token/removal');
      expect(server.requests[1].data, {'token': 't' * 30});
    });

    test('reads the statistics and the switches and sends one change', () async {
      server.respond = (r) => switch (r.uri.path) {
        '/api/v1/admin/notification-stats' => _json(200, {
          'sent': 9, 'pending': 1, 'skipped': 2, 'failed': 3,
          'events': {'opened': 4, 'clicked': 5, 'destinationOpened': 6},
        }),
        _ => _json(200, [
          {'kind': 'ADMIN_SUPPORT_MESSAGE', 'audience': 'ADMIN', 'enabled': false},
        ]),
      };
      final stats = await repository.statistics();
      expect((stats.sent, stats.failed, stats.destinationOpened), (9, 3, 6));
      final switches = await repository.setSwitch('ADMIN_SUPPORT_MESSAGE', enabled: false);
      expect(switches.single.audience, SwitchAudience.admin);
      expect(switches.single.enabled, isFalse);
      final put = server.requests.last;
      expect(put.method, 'PUT');
      final sent = put.data is String ? jsonDecode(put.data as String) : put.data;
      expect(sent, {
        'changes': [
          {'kind': 'ADMIN_SUPPORT_MESSAGE', 'enabled': false},
        ],
      });
    });

    test('turns refusals into named failures', () async {
      server.respond = (_) => _json(403, {'code': 'FORBIDDEN'});
      await expectLater(
        repository.switches(),
        throwsA(isA<AdminNotificationsException>().having((e) => e.reason, 'reason', AdminNotificationsFailure.forbidden)),
      );
    });
  });

  group('controllers', () {
    test('reading a notice drops the count at once and a refusal puts it back', () async {
      final fake = _Fake();
      final c = AdminInboxController(fake);
      await c.load();
      expect(c.inbox.unread, 2);
      await c.read(c.inbox.items.first);
      expect(c.inbox.unread, 1);
      expect(fake.read, ['a']);

      fake.markFails = const AdminNotificationsException(AdminNotificationsFailure.network);
      await c.read(c.inbox.items.last);
      expect(c.inbox.unread, 1, reason: 'the count went back');
      expect(c.inbox.items.last.read, isFalse);
    });

    test('a switch the server refuses goes back', () async {
      final fake = _Fake()..switchFails = const AdminNotificationsException(AdminNotificationsFailure.forbidden);
      final c = KindSwitchesController(fake);
      await c.load();
      await c.set(c.switches.last, false);
      expect(c.switches.last.enabled, isTrue);
      expect(c.failure, AdminNotificationsFailure.forbidden);
    });
  });

  group('screens', () {
    testWidgets('the inbox lists notices, marks the tapped one read and hands it on', (tester) async {
      final fake = _Fake();
      AdminNotice? opened;
      await tester.pumpWidget(_host(AdminInboxScreen(repository: fake, onOpenNotice: (n) => opened = n)));
      await tester.pumpAndSettle();
      expect(find.text('رسالة دعم جديدة'), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('notice-a')));
      await tester.pumpAndSettle();
      expect(opened?.actionValue, 'ticket-a');
      expect(fake.read, ['a']);
      await tester.tap(find.text('تعليم الكل كمقروء'));
      await tester.pumpAndSettle();
      expect(fake.readAllCalls, 1);
    });

    testWidgets('the inbox says so when it is empty', (tester) async {
      final fake = _Fake()..inboxValue = AdminInbox.empty;
      await tester.pumpWidget(_host(AdminInboxScreen(repository: fake, onOpenNotice: (_) {})));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد إشعارات.'), findsOneWidget);
    });

    testWidgets('the statistics screen shows the counts', (tester) async {
      await tester.pumpWidget(_host(DeliveryStatsScreen(repository: _Fake())));
      await tester.pumpAndSettle();
      expect(find.text('أُرسل'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('وصل إلى الصفحة'), findsOneWidget);
    });

    testWidgets('a switch flips and the kind has an Arabic name', (tester) async {
      final fake = _Fake();
      await tester.pumpWidget(_host(KindSwitchesScreen(repository: fake)));
      await tester.pumpAndSettle();
      expect(find.text('رسالة دعم جديدة من عضو'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('switch-ADMIN_SUPPORT_MESSAGE')));
      await tester.pumpAndSettle();
      final tile = tester.widget<SwitchListTile>(find.byKey(const ValueKey('switch-ADMIN_SUPPORT_MESSAGE')));
      expect(tile.value, isFalse);
    });

    testWidgets('the bell shows the unread count and refreshes when a push arrives', (tester) async {
      final fake = _Fake();
      final incoming = ValueNotifier<int>(0);
      await tester.pumpWidget(_host(Scaffold(
        appBar: AppBar(actions: [
          AdminNotificationBell(repository: fake, incoming: incoming, onOpenNotice: (_) {}),
        ]),
      )));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);
      fake.inboxValue = AdminInbox(unread: 5, items: [_notice('a')]);
      incoming.value++;
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);
      fake.inboxValue = AdminInbox(unread: 7, items: [_notice('a')]);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('7'), findsOneWidget, reason: 'resuming recounts');
    });
  });
}
