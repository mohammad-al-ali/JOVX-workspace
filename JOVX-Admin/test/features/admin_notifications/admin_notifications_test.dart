import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/data/api_admin_notifications_repository.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/domain/admin_notifications.dart';
import 'package:jovx_admin_flutter/features/admin_messages/domain/admin_messages.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_notification_bell.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_notifications_controllers.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_notifications_screen.dart';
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

AdminNotice _notice(
  String id, {
  bool read = false,
  DateTime? createdAt,
  String actionType = 'support_waiting',
  String title = 'رسالة دعم جديدة',
}) => AdminNotice(
  id: id,
  kind: 'ADMIN_SUPPORT_MESSAGE',
  title: title,
  body: 'سؤال عن البطاقة',
  read: read,
  createdAt: createdAt ?? DateTime(2026, 12, 16),
  actionType: actionType,
  actionValue: 'ticket-$id',
);

class _FakeMessages implements AdminMessagesRepository {
  List<SentMessage> rows = const [];
  final sent = <String>[];
  int historyCalls = 0;

  @override
  Future<int> audienceSize(MessageAudience audience) async => 7;

  @override
  Future<int> send({
    required MessageAudience audience,
    required String title,
    required String body,
    String? partnerId,
  }) async {
    sent.add('${audience.wire}|$title|$body');
    rows = [
      SentMessage(
        id: 'm${sent.length}',
        audience: audience,
        title: title,
        body: body,
        recipients: 7,
        sentAt: DateTime(2026, 12, 16, 9, 5),
      ),
      ...rows,
    ];
    return 7;
  }

  @override
  Future<List<SentMessage>> history() async {
    historyCalls++;
    return rows;
  }
}

class _Fake implements AdminNotificationsRepository {
  AdminInbox inboxValue = AdminInbox(unread: 2, items: [_notice('a'), _notice('b')]);
  Object? markFails;
  Completer<void>? markGate;
  Object? inboxFails;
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
    if (inboxFails != null) throw inboxFails!;
    return inboxValue;
  }

  @override
  Future<void> markRead(String id) async {
    if (markGate != null) await markGate!.future;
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
    final now = DateTime(2026, 12, 16, 12);

    Future<void> openScreen(
      WidgetTester tester, {
      required _Fake fake,
      _FakeMessages? messages,
      bool canSend = false,
      bool canSwitchKinds = false,
      AdminNotificationsTab tab = AdminNotificationsTab.inbox,
      void Function(AdminNotice)? onOpen,
      ValueListenable<int>? incoming,
    }) async {
      await tester.pumpWidget(_host(AdminNotificationsScreen(
        repository: fake,
        messagesRepository: messages ?? _FakeMessages(),
        canSend: canSend,
        canSwitchKinds: canSwitchKinds,
        initialTab: tab,
        incoming: incoming ?? ValueNotifier<int>(0),
        clock: () => now,
        onOpenNotice: onOpen ?? (_) {},
      )));
      await tester.pumpAndSettle();
    }

    testWidgets('the inbox puts unread first, marks the tapped one read and hands it on', (tester) async {
      final fake = _Fake()
        ..inboxValue = AdminInbox(unread: 2, items: [
          _notice('old', read: true, createdAt: DateTime(2026, 12, 1)),
          _notice('a', createdAt: DateTime(2026, 12, 16, 11, 30)),
          _notice('b', createdAt: DateTime(2026, 12, 16, 10)),
        ]);
      AdminNotice? opened;
      await openScreen(tester, fake: fake, onOpen: (n) => opened = n);
      expect(find.text('الإشعارات'), findsOneWidget);
      expect(find.text('تحتاج إجراء'), findsOneWidget);
      expect(find.text('أقدم'), findsOneWidget);
      expect(find.text('قبل 30 د'), findsOneWidget);
      expect(find.byKey(const ValueKey('unread-dot-a')), findsOneWidget);
      expect(find.byKey(const ValueKey('unread-dot-old')), findsNothing);
      final unreadY = tester.getTopLeft(find.byKey(const ValueKey('notice-a'))).dy;
      final readY = tester.getTopLeft(find.byKey(const ValueKey('notice-old'))).dy;
      expect(unreadY, lessThan(readY), reason: 'unread comes first');

      await tester.tap(find.byKey(const ValueKey('notice-a')));
      await tester.pumpAndSettle();
      expect(opened?.actionValue, 'ticket-a');
      expect(fake.read, ['a']);
      expect(find.byKey(const ValueKey('unread-dot-a')), findsNothing);
    });

    testWidgets('read-all marks everything read on the server and clears the unread marks', (tester) async {
      final fake = _Fake();
      await openScreen(tester, fake: fake);
      expect(find.byKey(const ValueKey('unread-dot-a')), findsOneWidget);
      await tester.tap(find.text('قراءة الكل'));
      await tester.pumpAndSettle();
      expect(fake.readAllCalls, 1);
      expect(find.byKey(const ValueKey('unread-dot-a')), findsNothing);
      expect(find.text('قراءة الكل'), findsNothing, reason: 'nothing left to read');
    });

    testWidgets('the inbox says so when it is empty', (tester) async {
      await openScreen(tester, fake: _Fake()..inboxValue = AdminInbox.empty);
      expect(find.text('لا توجد إشعارات.'), findsOneWidget);
    });

    testWidgets('a failed inbox says so and retries', (tester) async {
      final fake = _Fake()
        ..inboxFails = const AdminNotificationsException(AdminNotificationsFailure.network);
      await openScreen(tester, fake: fake);
      expect(find.text('تعذر الاتصال بالشبكة.'), findsOneWidget);
      fake.inboxFails = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('تعذر الاتصال بالشبكة.'), findsNothing);
      expect(find.byKey(const ValueKey('notice-a')), findsOneWidget);
    });

    testWidgets('a notice that points at a main tab closes the screen before handing it on', (tester) async {
      final fake = _Fake()
        ..inboxValue = AdminInbox(unread: 1, items: [_notice('a', actionType: 'dashboard')]);
      AdminNotice? opened;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => AdminNotificationsScreen(
                repository: fake,
                clock: () => now,
                onOpenNotice: (n) => opened = n,
              ),
            )),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notice-a')));
      await tester.pumpAndSettle();
      expect(opened, isNotNull);
      expect(find.byType(AdminNotificationsScreen), findsNothing);
    });

    testWidgets('an empty inbox can be pulled to refresh', (tester) async {
      final fake = _Fake()..inboxValue = AdminInbox.empty;
      await openScreen(tester, fake: fake);
      expect(fake.inboxCalls, 1);
      fake.inboxValue = AdminInbox(unread: 1, items: [_notice('late')]);
      await tester.fling(find.text('لا توجد إشعارات.'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(fake.inboxCalls, 2);
      expect(find.byKey(const ValueKey('notice-late')), findsOneWidget);
    });

    testWidgets('a failed inbox can be pulled to refresh', (tester) async {
      final fake = _Fake()
        ..inboxFails = const AdminNotificationsException(AdminNotificationsFailure.network);
      await openScreen(tester, fake: fake);
      fake.inboxFails = null;
      await tester.fling(find.text('تعذر الاتصال بالشبكة.'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('notice-a')), findsOneWidget);
    });

    testWidgets('an empty sent list can be pulled to refresh', (tester) async {
      final messages = _FakeMessages();
      await openScreen(tester, fake: _Fake(), messages: messages, canSend: true, tab: AdminNotificationsTab.sent);
      expect(messages.historyCalls, 1);
      await tester.fling(find.text('لا توجد رسائل مرسلة بعد.'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(messages.historyCalls, 2);
    });

    testWidgets('the refresh button reloads the tab that is open', (tester) async {
      final fake = _Fake();
      final messages = _FakeMessages();
      await openScreen(tester, fake: fake, messages: messages, canSend: true);
      await tester.tap(find.byTooltip('تحديث'));
      await tester.pumpAndSettle();
      expect((fake.inboxCalls, messages.historyCalls), (2, 1));

      await tester.tap(find.text('المرسَل'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('تحديث'));
      await tester.pumpAndSettle();
      expect((fake.inboxCalls, messages.historyCalls), (2, 2));
    });

    testWidgets('a push arriving while the inbox is open loads the new notice', (tester) async {
      final fake = _Fake()..inboxValue = AdminInbox.empty;
      final incoming = ValueNotifier<int>(0);
      await openScreen(tester, fake: fake, incoming: incoming);
      expect(find.text('لا توجد إشعارات.'), findsOneWidget);
      fake.inboxValue = AdminInbox(unread: 1, items: [_notice('pushed')]);
      incoming.value++;
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('notice-pushed')), findsOneWidget);
    });

    testWidgets('a main-tab notice waits for mark-read before closing, and opens even if marking fails', (tester) async {
      final gate = Completer<void>();
      final fake = _Fake()
        ..markGate = gate
        ..inboxValue = AdminInbox(unread: 1, items: [_notice('a', actionType: 'dashboard')]);
      var opened = 0;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => AdminNotificationsScreen(
                repository: fake,
                incoming: ValueNotifier<int>(0),
                clock: () => now,
                onOpenNotice: (_) => opened++,
              ),
            )),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notice-a')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminNotificationsScreen), findsOneWidget, reason: 'still waiting for the server');
      expect(opened, 0);

      fake.markFails = const AdminNotificationsException(AdminNotificationsFailure.network);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AdminNotificationsScreen), findsNothing);
      expect(opened, 1, reason: 'the destination opens even when marking read failed');
    });

    testWidgets('without the sending capability there is only the inbox', (tester) async {
      await openScreen(tester, fake: _Fake(), tab: AdminNotificationsTab.sent);
      expect(find.text('المرسَل'), findsNothing);
      expect(find.byKey(const ValueKey('compose-button')), findsNothing);
      expect(find.text('إرسال رسالة'), findsNothing);
      expect(find.byKey(const ValueKey('notifications-menu')), findsNothing);
      expect(find.byKey(const ValueKey('notice-a')), findsOneWidget, reason: 'the inbox is still there');
    });

    testWidgets('with the sending capability: tabs with the unread count, the send button and the statistics item', (tester) async {
      await openScreen(tester, fake: _Fake(), canSend: true);
      expect(find.text('الوارد (2)'), findsOneWidget);
      expect(find.text('المرسَل'), findsOneWidget);
      expect(find.byKey(const ValueKey('compose-button')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notifications-menu')));
      await tester.pumpAndSettle();
      expect(find.text('إحصاءات الإرسال'), findsOneWidget);
      expect(find.text('تشغيل أنواع الإشعارات'), findsNothing, reason: 'switches are for SUPER_ADMIN only');
    });

    testWidgets('the switches item shows only when canSwitchKinds is set', (tester) async {
      await openScreen(tester, fake: _Fake(), canSend: true, canSwitchKinds: true);
      await tester.tap(find.byKey(const ValueKey('notifications-menu')));
      await tester.pumpAndSettle();
      expect(find.text('إحصاءات الإرسال'), findsOneWidget);
      expect(find.text('تشغيل أنواع الإشعارات'), findsOneWidget);
    });

    testWidgets('the sent tab lists the messages already sent and read-all only belongs to the inbox', (tester) async {
      final messages = _FakeMessages()
        ..rows = [
          SentMessage(
            id: 'm1',
            audience: MessageAudience.partners,
            title: 'تنبيه الشركاء',
            body: 'نص',
            recipients: 9,
            sentAt: DateTime(2026, 12, 16, 9, 5),
          ),
        ];
      await openScreen(tester, fake: _Fake(), messages: messages, canSend: true, tab: AdminNotificationsTab.sent);
      expect(find.text('تنبيه الشركاء'), findsOneWidget);
      expect(find.text('كل الشركاء · وصلت إلى 9 · 2026-12-16 09:05'), findsOneWidget);
      expect(find.text('قراءة الكل'), findsNothing);
    });

    testWidgets('a sent message shows up in the sent tab after the compose screen returns', (tester) async {
      final messages = _FakeMessages();
      await openScreen(tester, fake: _Fake(), messages: messages, canSend: true);
      await tester.tap(find.byKey(const ValueKey('compose-button')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminNotificationsScreen), findsNothing, reason: 'the compose form is a screen of its own');
      expect(find.text('سجل الرسائل'), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, 'عنوان الرسالة'), 'عرض');
      await tester.enterText(find.widgetWithText(TextField, 'نص الرسالة'), 'خصم اليوم');
      await tester.tap(find.text('إرسال').last);
      await tester.pumpAndSettle();
      expect(messages.sent, isEmpty, reason: 'nothing is sent before the confirmation');
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('إرسال')));
      await tester.pumpAndSettle();

      expect(messages.sent, ['MEMBERS|عرض|خصم اليوم']);
      expect(find.byType(AdminNotificationsScreen), findsOneWidget, reason: 'back on the unified screen');
      expect(find.text('عرض'), findsOneWidget, reason: 'the sent tab shows the new message');
      expect(find.text('تم إرسال الرسالة إلى 7.'), findsOneWidget);
      expect(messages.historyCalls, 2, reason: 'the list was refreshed after the send');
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

    testWidgets('the bell opens the one notifications screen with what the staff member may do', (tester) async {
      final fake = _Fake();
      await tester.pumpWidget(_host(Scaffold(
        appBar: AppBar(actions: [
          AdminNotificationBell(
            repository: fake,
            messagesRepository: _FakeMessages(),
            incoming: ValueNotifier<int>(0),
            canSend: true,
            onOpenNotice: (_) {},
          ),
        ]),
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('الإشعارات'));
      await tester.pumpAndSettle();
      expect(find.byType(AdminNotificationsScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('compose-button')), findsOneWidget);
      expect(find.text('المرسَل'), findsOneWidget);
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
