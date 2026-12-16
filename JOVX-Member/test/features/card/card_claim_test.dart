import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_card_claim_strings.dart';
import 'package:jovx_flutter_clean/features/card/data/api_card_claim_repository.dart';
import 'package:jovx_flutter_clean/features/card/domain/card_claim_repository.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_activation_screen.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_claim_controller.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body, {Map<String, List<String>> headers = const {}}) =>
    ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: ['application/json'],
      ...headers,
    });

class _FakeRepository implements CardClaimRepository {
  _FakeRepository(this.answer);
  Future<CardClaimResult> Function() answer;
  final calls = <Map<String, String>>[];

  @override
  Future<CardClaimResult> claim({required String cardCode, required String phone, required String pin}) {
    calls.add({'cardCode': cardCode, 'phone': phone, 'pin': pin});
    return answer();
  }
}

const _code = 'QUJDRDEyMzQ1Ng==';

void main() {
  group('ApiCardClaimRepository', () {
    ApiCardClaimRepository repo(_Server server) =>
        ApiCardClaimRepository(api: spring.JovxApi(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server));

    test('success sends the three fields and returns no recovery code', () async {
      final server = _Server((_) => _json(200, <String, Object?>{'recoveryCode': null}));
      final result = await repo(server).claim(cardCode: _code, phone: '0912345678', pin: '048291');
      expect(result.recoveryCode, isNull);
      expect(server.calls.single.path, '/api/v1/member/claim');
      expect(jsonDecode(jsonEncode(server.calls.single.data)), {'cardCode': _code, 'phone': '0912345678', 'pin': '048291'});
    });

    test('an older membership gets its first recovery code', () async {
      final result = await repo(_Server((_) => _json(200, {'recoveryCode': 'RC-AAAA'})))
          .claim(cardCode: _code, phone: '09', pin: '048291');
      expect(result.recoveryCode, 'RC-AAAA');
    });

    Future<CardClaimFailure> failure(int status, Map<String, Object?> body,
        {Map<String, List<String>> headers = const {}}) async {
      try {
        await repo(_Server((_) => _json(status, body, headers: headers)))
            .claim(cardCode: _code, phone: '09', pin: '048291');
      } on CardClaimFailure catch (f) {
        return f;
      }
      fail('expected a failure');
    }

    test('each server error maps to its problem', () async {
      final cases = <(int, String, CardClaimProblem)>[
        (400, 'CARD_CLAIM_REJECTED', CardClaimProblem.rejected),
        (400, 'INVALID_REQUEST', CardClaimProblem.invalidRequest),
        (400, 'PIN_TOO_WEAK', CardClaimProblem.weakPin),
        (409, 'CARD_SUSPENDED', CardClaimProblem.suspended),
        (409, 'ACCOUNT_ALREADY_CLAIMED', CardClaimProblem.alreadyClaimed),
        (413, 'REQUEST_TOO_LARGE', CardClaimProblem.tooLarge),
        (429, 'RATE_LIMITED', CardClaimProblem.rateLimited),
        (500, 'INTERNAL_ERROR', CardClaimProblem.unknown),
      ];
      for (final (status, code, problem) in cases) {
        expect((await failure(status, {'code': code, 'status': status})).problem, problem, reason: code);
      }
    });

    test('a rate limit keeps the wait the server asked for', () async {
      final f = await failure(429, {'code': 'RATE_LIMITED'}, headers: {'retry-after': ['120']});
      expect(f.retryAfter, const Duration(seconds: 120));
    });

    test('no connection is a network problem', () async {
      final server = _Server((o) => throw DioException(requestOptions: o, type: DioExceptionType.connectionError));
      await expectLater(
        repo(server).claim(cardCode: _code, phone: '09', pin: '048291'),
        throwsA(isA<CardClaimFailure>().having((f) => f.problem, 'problem', CardClaimProblem.network)),
      );
    });
  });

  group('messages', () {
    test('rejected never says which of card or phone was wrong', () {
      final text = JovxCardClaimStrings.problem(CardClaimProblem.rejected);
      expect(text, contains('رمز البطاقة ورقم الهاتف'));
    });

    test('every problem has its own non-empty message', () {
      final texts = {for (final p in CardClaimProblem.values) JovxCardClaimStrings.problem(p)};
      expect(texts.length, CardClaimProblem.values.length);
      expect(texts, isNot(contains('')));
    });

    test('a rate limit says the wait in minutes, rounded up', () {
      expect(JovxCardClaimStrings.problem(CardClaimProblem.rateLimited, retryAfter: const Duration(seconds: 61)),
          contains('2 دقيقة'));
    });
  });

  group('CardClaimRules', () {
    test('a printed Base64 code is kept exactly as scanned', () {
      expect(CardClaimRules.cardCode('  $_code\n'), _code);
      expect(CardClaimRules.cardCode('abC+/=._-9'), 'abC+/=._-9');
    });

    test('a value the server could not know is not a card code', () {
      for (final bad in ['', '   ', 'abc', 'https://x.test/card?code=1', '{"code":"ABCD"}', 'AB CD', 'x' * 129]) {
        expect(CardClaimRules.cardCode(bad), isNull, reason: bad);
      }
    });
  });

  group('CardClaimController', () {
    late _FakeRepository repository;
    late CardClaimController controller;

    setUp(() {
      repository = _FakeRepository(() async => const CardClaimResult());
      controller = CardClaimController(repository: repository)..enterCodeManually();
    });

    Future<void> submit({String code = _code, String phone = '0912345678', String pin = '048291', String? confirm}) =>
        controller.submit(cardCode: code, phone: phone, pin: pin, pinConfirmation: confirm ?? pin);

    test('a PIN that is not 6 digits is rejected before any call', () async {
      for (final pin in ['', '12345', '1234567', '12a456']) {
        await submit(pin: pin);
        expect(controller.problem, CardClaimProblem.pinFormat, reason: pin);
      }
      expect(repository.calls, isEmpty);
    });

    test('a PIN typed differently twice is rejected before any call', () async {
      await submit(pin: '048291', confirm: '048292');
      expect(controller.problem, CardClaimProblem.pinMismatch);
      expect(repository.calls, isEmpty);
    });

    test('an empty phone or unreadable card code is rejected before any call', () async {
      await submit(phone: '  ');
      expect(controller.problem, CardClaimProblem.phoneMissing);
      await submit(code: 'x');
      expect(controller.problem, CardClaimProblem.unreadableCard);
      expect(repository.calls, isEmpty);
    });

    test('success without a recovery code goes straight to done', () async {
      await submit();
      expect(repository.calls.single, {'cardCode': _code, 'phone': '0912345678', 'pin': '048291'});
      expect(controller.step, CardClaimStep.done);
      expect(controller.recoveryCode, isEmpty);
    });

    test('a recovery code is shown first, once, then done', () async {
      repository.answer = () async => const CardClaimResult(recoveryCode: 'RC-1234');
      await submit();
      expect(controller.step, CardClaimStep.recovery);
      expect(controller.recoveryCode, 'RC-1234');
      controller.recoverySaved();
      expect(controller.step, CardClaimStep.done);
      expect(controller.recoveryCode, isEmpty);
    });

    test('a server failure keeps the form and shows its problem', () async {
      repository.answer = () async => throw const CardClaimFailure(CardClaimProblem.alreadyClaimed);
      await submit();
      expect(controller.step, CardClaimStep.form);
      expect(controller.problem, CardClaimProblem.alreadyClaimed);
      expect(controller.busy, isFalse);
    });

    test('an unexpected error is the generic problem', () async {
      repository.answer = () async => throw StateError('boom');
      await submit();
      expect(controller.problem, CardClaimProblem.unknown);
    });

    test('a scan that is not a card code keeps scanning; a good one opens the form', () {
      final scanning = CardClaimController(repository: repository);
      expect(scanning.onScanned('https://x.test/?c=1'), isFalse);
      expect(scanning.step, CardClaimStep.scan);
      expect(scanning.problem, CardClaimProblem.unreadableCard);
      expect(scanning.onScanned(' $_code '), isTrue);
      expect(scanning.step, CardClaimStep.form);
      expect(scanning.cardCode, _code);
      expect(scanning.problem, isNull);
    });
  });

  group('CardActivationScreen', () {
    Future<void> pump(WidgetTester tester, CardClaimController controller, double scale) async {
      tester.view.physicalSize = const Size(320 * 2, 640 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: CardActivationScreen(controller: controller),
      ));
    }

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('form, error, recovery and done fit 320 wide at x$scale', (tester) async {
        final repository = _FakeRepository(() async => const CardClaimResult(recoveryCode: 'RC-AAAA-BBBB-CCCC-DDDD'));
        final controller = CardClaimController(repository: repository)..enterCodeManually();
        await pump(tester, controller, scale);
        expect(tester.takeException(), isNull);

        await controller.submit(cardCode: _code, phone: '', pin: '', pinConfirmation: '');
        await tester.pump();
        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pump();
        expect(find.text(JovxCardClaimStrings.problem(CardClaimProblem.phoneMissing), skipOffstage: false), findsOneWidget);
        expect(tester.takeException(), isNull);

        await controller.submit(cardCode: _code, phone: '0912345678', pin: '048291', pinConfirmation: '048291');
        await tester.pump();
        expect(find.text('RC-AAAA-BBBB-CCCC-DDDD', skipOffstage: false), findsOneWidget);
        expect(tester.takeException(), isNull);

        controller.recoverySaved();
        await tester.pump();
        expect(find.text(JovxCardClaimStrings.doneHeading), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('no recovery step without a recovery code, and done returns to the previous screen', (tester) async {
      final repository = _FakeRepository(() async => const CardClaimResult());
      final controller = CardClaimController(repository: repository)..enterCodeManually();
      tester.view.physicalSize = const Size(320 * 2, 640 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => CardActivationScreen(controller: controller)),
              ),
              child: const Text('sign-in'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('sign-in'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, JovxCardClaimStrings.cardCodeLabel), _code);
      await tester.enterText(find.widgetWithText(TextField, JovxCardClaimStrings.phoneLabel), '0912345678');
      await tester.enterText(find.widgetWithText(TextField, JovxCardClaimStrings.pinLabel), '048291');
      await tester.enterText(find.widgetWithText(TextField, JovxCardClaimStrings.pinConfirmLabel), '048291');
      await tester.tap(find.text(JovxCardClaimStrings.submit));
      await tester.pumpAndSettle();

      expect(find.text(JovxCardClaimStrings.recoveryHeading), findsNothing);
      expect(find.text(JovxCardClaimStrings.doneHeading), findsOneWidget);
      expect(repository.calls.single['pin'], '048291');

      await tester.tap(find.text(JovxCardClaimStrings.doneButton));
      await tester.pumpAndSettle();
      expect(find.text('sign-in'), findsOneWidget);
      expect(find.text(JovxCardClaimStrings.doneHeading), findsNothing);
    });
  });
}
