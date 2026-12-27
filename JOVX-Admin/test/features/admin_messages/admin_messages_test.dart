import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/admin_messages/data/api_admin_messages_repository.dart';
import 'package:jovx_admin_flutter/features/admin_messages/domain/admin_messages.dart';
import 'package:jovx_admin_flutter/features/admin_messages/presentation/admin_messages_controller.dart';
import 'package:jovx_admin_flutter/features/admin_messages/presentation/admin_compose_screen.dart';
import 'package:jovx_admin_flutter/features/admin_messages/presentation/admin_messages_strings.dart';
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

class _Fake implements AdminMessagesRepository {
  final sent = <String>[];
  int size = 7;
  int reached = 7;
  List<SentMessage> rows = const [];
  AdminMessagesException? sendFails;
  int historyCalls = 0;

  @override
  Future<int> audienceSize(MessageAudience audience) async => size;

  @override
  Future<int> send({
    required MessageAudience audience,
    required String title,
    required String body,
    String? partnerId,
  }) async {
    if (sendFails != null) throw sendFails!;
    sent.add('${audience.wire}|$title|$body');
    return reached;
  }

  @override
  Future<List<SentMessage>> history() async {
    historyCalls++;
    return rows;
  }
}

void main() {
  group('ApiAdminMessagesRepository', () {
    late _Server server;
    late ApiAdminMessagesRepository repository;
    var ids = 0;

    setUp(() {
      ids = 0;
      server = _Server();
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _Tokens())
        ..httpClientAdapter = server;
      repository = ApiAdminMessagesRepository(
        JovxApi(dio),
        newRequestId: () => 'request-${++ids}',
      );
    });

    test('asks the server how many a message would reach', () async {
      server.respond = (_) =>
          _json(200, {'audience': 'PARTNERS', 'accounts': 12});
      expect(await repository.audienceSize(MessageAudience.partners), 12);
      final request = server.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/v1/admin/messages/audience');
      expect(request.uri.queryParameters, {'audience': 'PARTNERS'});
    });

    test(
      'sends the trimmed text to the chosen audience and returns who it reached',
      () async {
        server.respond = (_) => _json(201, {'recipients': 5});
        final reached = await repository.send(
          audience: MessageAudience.members,
          title: ' عرض ',
          body: ' خصم ',
        );
        expect(reached, 5);
        final request = server.requests.single;
        expect(request.method, 'POST');
        expect(request.uri.path, '/api/v1/admin/messages');
        expect(request.data, isA<Map>());
        final sent = request.data as Map;
        expect(sent, {
          'requestId': 'request-1',
          'audience': 'MEMBERS',
          'title': 'عرض',
          'body': 'خصم',
        });
      },
    );

    test(
      'repeating a message after a lost answer keeps its request id, a new text gets a new one',
      () async {
        server.respond = (_) =>
            _json(500, {'code': 'INTERNAL_ERROR', 'status': 500});
        await expectLater(
          repository.send(
            audience: MessageAudience.members,
            title: 'a',
            body: 'b',
          ),
          throwsA(isA<AdminMessagesException>()),
        );
        server.respond = (_) => _json(201, {'recipients': 1});
        await repository.send(
          audience: MessageAudience.members,
          title: 'a',
          body: 'b',
        );
        await repository.send(
          audience: MessageAudience.members,
          title: 'a',
          body: 'b',
        );
        String idOf(int i) =>
            (server.requests[i].data as Map)['requestId'] as String;
        expect(idOf(0), idOf(1), reason: 'the retry is the same message');
        expect(
          idOf(2),
          isNot(idOf(1)),
          reason: 'sent again on purpose after it succeeded',
        );
      },
    );

    test('a refusal is final, so the next try uses a new id', () async {
      server.respond = (_) =>
          _json(400, {'code': 'MESSAGE_REQUIRED', 'status': 400});
      await expectLater(
        repository.send(
          audience: MessageAudience.members,
          title: 'a',
          body: 'b',
        ),
        throwsA(
          isA<AdminMessagesException>().having(
            (e) => e.reason,
            'reason',
            AdminMessagesFailure.invalid,
          ),
        ),
      );
      server.respond = (_) => _json(201, {'recipients': 1});
      await repository.send(
        audience: MessageAudience.members,
        title: 'a',
        body: 'b',
      );
      String idOf(int i) =>
          (server.requests[i].data as Map)['requestId'] as String;
      expect(idOf(1), isNot(idOf(0)));
    });

    test('reads the history', () async {
      server.respond = (_) => _json(200, [
        {
          'id': 'm1',
          'audience': 'MEMBERS',
          'title': 'عرض',
          'body': 'خصم',
          'recipients': 4,
          'createdAt': '2026-12-16T09:00:00Z',
        },
        {'title': 'no id'},
      ]);
      final rows = await repository.history();
      expect(rows, hasLength(1));
      expect(rows.single.audience, MessageAudience.members);
      expect(rows.single.recipients, 4);
      expect(rows.single.sentAt, isNotNull);
    });

    test('failures keep their reason', () async {
      Future<AdminMessagesFailure> reasonFor(int status) async {
        server.respond = (_) => _json(status, {'code': 'X', 'status': status});
        try {
          await repository.audienceSize(MessageAudience.members);
        } on AdminMessagesException catch (error) {
          return error.reason;
        }
        fail('expected a failure');
      }

      expect(await reasonFor(401), AdminMessagesFailure.sessionEnded);
      expect(await reasonFor(403), AdminMessagesFailure.forbidden);
      expect(await reasonFor(400), AdminMessagesFailure.invalid);
      expect(await reasonFor(500), AdminMessagesFailure.unknown);
    });
  });

  group('AdminComposeScreen', () {
    // The compose screen closes with the number it reached on success.
    Future<({_Fake fake, List<int?> results})> open(
      WidgetTester tester, {
      void Function(_Fake)? setUp,
    }) async {
      final fake = _Fake();
      setUp?.call(fake);
      final controller = AdminMessagesController(fake);
      addTearDown(controller.dispose);
      final results = <int?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await Navigator.of(context).push<int>(
                  MaterialPageRoute<int>(
                    builder: (_) => AdminComposeScreen(controller: controller),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return (fake: fake, results: results);
    }

    Future<void> fill(WidgetTester tester, String title, String body) async {
      await tester.enterText(find.widgetWithText(TextField, 'عنوان الرسالة'), title);
      await tester.enterText(find.widgetWithText(TextField, 'نص الرسالة'), body);
    }

    Future<void> confirm(WidgetTester tester) async {
      await tester.tap(
        find.descendant(of: find.byType(AlertDialog), matching: find.text('إرسال')),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'nothing is sent until the confirmation shows the count and the text and is accepted',
      (tester) async {
        final (:fake, :results) = await open(tester);
        expect(find.text('سجل الرسائل'), findsNothing, reason: 'no history under the form');
        expect(find.byTooltip('إحصاءات الإرسال'), findsNothing);
        await fill(tester, 'عرض', 'خصم اليوم');
        await tester.tap(find.text('إرسال').last);
        await tester.pumpAndSettle();

        expect(find.text('تأكيد الإرسال'), findsOneWidget);
        expect(find.textContaining('كل الأعضاء (7)'), findsOneWidget);
        expect(find.textContaining('خصم اليوم'), findsWidgets);
        expect(fake.sent, isEmpty);

        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
        expect(fake.sent, isEmpty, reason: 'cancelling sends nothing');
        expect(results, isEmpty);

        await tester.tap(find.text('إرسال').last);
        await tester.pumpAndSettle();
        await confirm(tester);
        expect(fake.sent, ['MEMBERS|عرض|خصم اليوم']);
        expect(results, [7], reason: 'the screen closed with how many it reached');
        expect(fake.historyCalls, 1, reason: 'the sent list is refreshed after sending');
      },
    );

    testWidgets('partners can be chosen and the confirmation names them', (tester) async {
      final (:fake, results: _) = await open(tester, setUp: (f) => f.size = 3);
      await tester.tap(find.text('كل الشركاء'));
      await tester.pumpAndSettle();
      await fill(tester, 'تنبيه', 'نص');
      await tester.tap(find.text('إرسال').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('كل الشركاء (3)'), findsOneWidget);
      await confirm(tester);
      expect(fake.sent, ['PARTNERS|تنبيه|نص']);
    });

    testWidgets('an empty title or text asks nothing of the server', (tester) async {
      final (:fake, :results) = await open(tester);
      await tester.tap(find.text('إرسال').last);
      await tester.pumpAndSettle();
      expect(find.text('العنوان والنص مطلوبان.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(fake.sent, isEmpty);
      expect(results, isEmpty);
    });

    testWidgets('a failed send says so, keeps the text and stays open for a retry', (tester) async {
      final (:fake, :results) = await open(
        tester,
        setUp: (f) => f.sendFails = const AdminMessagesException(AdminMessagesFailure.network),
      );
      await fill(tester, 'عرض', 'خصم');
      await tester.tap(find.text('إرسال').last);
      await tester.pumpAndSettle();
      await confirm(tester);
      expect(find.textContaining('لن تصل الرسالة مرتين'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'عرض'), findsOneWidget, reason: 'the text is kept');
      expect(fake.sent, isEmpty);
      expect(results, isEmpty);
    });

    testWidgets('a message that reached nobody closes with zero and is reported as such', (tester) async {
      final (fake: _, :results) = await open(tester, setUp: (f) => f.reached = 0);
      await fill(tester, 'عرض', 'خصم');
      await tester.tap(find.text('إرسال').last);
      await tester.pumpAndSettle();
      await confirm(tester);
      expect(results, [0]);
      expect(const AdminMessagesStrings().sent(0), contains('لم تصل الرسالة إلى أحد'));
    });
  });

  group('AdminMessagesController', () {
    test('the audience cannot change while a send is running', () async {
      final fake = _Fake();
      final controller = AdminMessagesController(fake);
      addTearDown(controller.dispose);
      controller.chooseAudience(MessageAudience.partners);
      expect(controller.audience, MessageAudience.partners);
      final sending = controller.audienceSize();
      expect(controller.busy, isTrue);
      controller.chooseAudience(MessageAudience.members);
      expect(controller.audience, MessageAudience.partners);
      await sending;
      expect(controller.busy, isFalse);
    });
  });
}
