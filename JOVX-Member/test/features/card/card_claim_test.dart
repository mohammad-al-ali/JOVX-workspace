import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_card_claim_strings.dart';
import 'package:jovx_flutter_clean/features/card/data/api_card_claim_repository.dart';
import 'package:jovx_flutter_clean/features/card/data/preferences_card_memory.dart';
import 'package:jovx_flutter_clean/features/card/domain/card_claim_repository.dart';
import 'package:jovx_flutter_clean/features/card/domain/card_memory.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_sign_in_screen.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_claim_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  _FakeRepository(this.answer, {CardState state = CardState.fresh}) : cardState = (() async => state);
  Future<CardState> Function() cardState;
  final asked = <String>[];

  @override
  Future<CardState> state({required String cardCode}) {
    asked.add(cardCode);
    return cardState();
  }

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

    test('a scanned card is asked about, and each state has its own meaning', () async {
      for (final (word, state) in [
        ('NEW', CardState.fresh),
        ('ACTIVATED', CardState.activated),
        ('SUSPENDED', CardState.suspended),
        ('UNKNOWN', CardState.unknown),
      ]) {
        final server = _Server((_) => _json(200, {'state': word}));
        expect(await repo(server).state(cardCode: _code), state);
        expect(server.calls.single.path, '/api/v1/member/card-state');
        expect(jsonDecode(jsonEncode(server.calls.single.data)), anyOf({'cardCode': _code}, jsonEncode({'cardCode': _code})));
      }
      await expectLater(
        repo(_Server((_) => _json(200, {'state': 'LATER'}))).state(cardCode: _code),
        throwsA(isA<CardClaimFailure>()),
      );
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

  test('the phone remembers a card by its fingerprint, never its code', () async {
    SharedPreferences.setMockInitialValues({});
    final memory = PreferencesCardMemory();
    expect(await memory.knows(_code), isFalse);
    await memory.remember(_code);
    expect(await PreferencesCardMemory().knows(_code), isTrue);
    expect(await memory.knows('OTHER-CARD'), isFalse);
    final preferences = await SharedPreferences.getInstance();
    expect([for (final key in preferences.getKeys()) '${preferences.get(key)}'].join(), isNot(contains(_code)));
    await memory.forget(_code);
    expect(await memory.knows(_code), isFalse);
  });

  group('CardClaimController', () {
    late _FakeRepository repository;
    late _Memory memory;
    late CardClaimController controller;

    setUp(() {
      repository = _FakeRepository(() async => const CardClaimResult());
      memory = _Memory();
      controller = CardClaimController(repository: repository, memory: memory);
    });

    Future<void> scan([CardState? state]) async {
      if (state != null) repository.cardState = () async => state;
      expect(controller.onScanned(' $_code '), isTrue);
      expect(controller.step, CardClaimStep.checking);
      await pumpEventQueue();
    }

    Future<void> submit({String phone = '0912345678', String pin = '048291', String? confirm}) =>
        controller.submit(phone: phone, pin: pin, pinConfirmation: confirm ?? pin);

    test('the server decides the step after the scan', () async {
      for (final (state, step, problem) in [
        (CardState.activated, CardClaimStep.pin, null),
        (CardState.fresh, CardClaimStep.form, null),
        (CardState.suspended, CardClaimStep.stopped, CardClaimProblem.suspended),
        (CardState.unknown, CardClaimStep.stopped, CardClaimProblem.unknownCard),
      ]) {
        await scan(state);
        expect(controller.step, step, reason: state.name);
        expect(controller.problem, problem, reason: state.name);
        expect(controller.cardCode, _code);
        controller.rescan();
      }
    });

    test('a card this phone knows goes to its PIN without asking the server', () async {
      memory.cards.add(_code);
      await scan(CardState.fresh);
      expect(controller.step, CardClaimStep.pin);
      expect(repository.asked, isEmpty);

      // Refused: the note may be out of date, so the next scan asks.
      await controller.signInAnswered(signedIn: false);
      controller.rescan();
      await scan(CardState.activated);
      expect(repository.asked, [_code]);
      expect(memory.cards, isEmpty);
      await controller.signInAnswered(signedIn: true);
      expect(memory.cards, {_code});
    });

    test('a scan that is not a card code keeps scanning and asks nothing', () {
      expect(controller.onScanned('https://x.test/?c=1'), isFalse);
      expect(controller.step, CardClaimStep.scan);
      expect(controller.problem, CardClaimProblem.unreadableCard);
      expect(repository.asked, isEmpty);
    });

    test('the camera reading the same card again asks once', () async {
      controller.onScanned(_code);
      expect(controller.onScanned(_code), isFalse);
      await pumpEventQueue();
      expect(repository.asked, [_code]);
    });

    test('no connection offers the same card again', () async {
      repository.cardState = () async => throw const CardClaimFailure(CardClaimProblem.network);
      await scan();
      expect(controller.step, CardClaimStep.stopped);
      expect(controller.canRetry, isTrue);
      repository.cardState = () async => CardState.activated;
      controller.retry();
      await pumpEventQueue();
      expect(controller.step, CardClaimStep.pin);
      expect(repository.asked, [_code, _code]);
    });

    test('a typed code is asked about too, and an unknown one goes back to typing', () async {
      repository.cardState = () async => CardState.unknown;
      controller.enterCodeManually();
      controller.submitCode('x');
      expect(controller.problem, CardClaimProblem.unreadableCard);
      expect(controller.step, CardClaimStep.typeCode);
      controller.submitCode(_code);
      await pumpEventQueue();
      expect(controller.canRetry, isFalse);
      controller.again();
      expect(controller.step, CardClaimStep.typeCode);
    });

    test('leaving while the server is asked is harmless', () async {
      controller.onScanned(_code);
      controller.dispose();
      await pumpEventQueue();
    });

    test('the form checks the phone and both PINs before any call', () async {
      await scan();
      await submit(phone: '  ');
      expect(controller.problem, CardClaimProblem.phoneMissing);
      for (final pin in ['', '12345', '1234567', '12a456']) {
        await submit(pin: pin);
        expect(controller.problem, CardClaimProblem.pinFormat, reason: pin);
      }
      await submit(confirm: '048292');
      expect(controller.problem, CardClaimProblem.pinMismatch);
      expect(repository.calls, isEmpty);
    });

    test('the first PIN sends the scanned card and ends on the PIN step', () async {
      await scan();
      await submit();
      expect(repository.calls.single, {'cardCode': _code, 'phone': '0912345678', 'pin': '048291'});
      expect(controller.step, CardClaimStep.pin);
      expect(controller.justActivated, isTrue);
      expect(memory.cards, {_code});
    });

    test('a recovery code is shown first, once, then the PIN', () async {
      repository.answer = () async => const CardClaimResult(recoveryCode: 'RC-1234');
      await scan();
      await submit();
      expect(controller.step, CardClaimStep.recovery);
      expect(controller.recoveryCode, 'RC-1234');
      controller.recoverySaved();
      expect(controller.step, CardClaimStep.pin);
      expect(controller.recoveryCode, isEmpty);
    });

    test('a phone that is not the card\'s keeps the form', () async {
      repository.answer = () async => throw const CardClaimFailure(CardClaimProblem.rejected);
      await scan();
      await submit();
      expect(controller.step, CardClaimStep.form);
      expect(controller.problem, CardClaimProblem.rejected);
      expect(controller.busy, isFalse);
    });

    test('a card activated in the meantime asks for its PIN', () async {
      repository.answer = () async => throw const CardClaimFailure(CardClaimProblem.alreadyClaimed);
      await scan();
      await submit();
      expect(controller.step, CardClaimStep.pin);
      expect(controller.justActivated, isFalse);
      expect(controller.problem, isNull);
    });
  });

  group('CardSignInScreen', () {
    late _FakeRepository repository;
    late _Memory memory;
    late CardClaimController controller;
    late _App app;

    setUp(() {
      repository = _FakeRepository(() async => const CardClaimResult());
      memory = _Memory();
      controller = CardClaimController(repository: repository, memory: memory);
      app = _App();
    });

    /// Opens the screen over a first page, as the app does.
    Future<void> open(WidgetTester tester, {double scale = 1}) async {
      tester.view.physicalSize = const Size(320 * 2, 640 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => app.usePhone = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => CardSignInScreen(app: app, controller: controller)),
              ),
              child: const Text('first page'),
            ),
          ),
        ),
      ));
      controller.enterCodeManually();
      await tester.tap(find.text('first page'));
      await tester.pumpAndSettle();
    }

    Future<void> card(WidgetTester tester, CardState state) async {
      repository.cardState = () async => state;
      controller.submitCode(_code);
      await tester.pumpAndSettle();
    }

    testWidgets('an activated card asks for the PIN alone, and the sixth digit signs in', (tester) async {
      await open(tester);
      await card(tester, CardState.activated);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text(_code), findsNothing);

      await tester.enterText(find.byKey(const Key('card-pin')), '04829');
      expect(app.tried, isEmpty);
      await tester.enterText(find.byKey(const Key('card-pin')), '048291');
      await tester.pumpAndSettle();
      expect(app.tried, ['$_code/048291']);
      expect(find.text('first page'), findsOneWidget);
      expect(find.byType(CardSignInScreen), findsNothing);
    });

    testWidgets('a wrong PIN says so, empties the field and lets him try again', (tester) async {
      app
        ..answer = false
        ..error = 'left by another screen';
      await open(tester);
      await card(tester, CardState.activated);
      expect(find.byKey(const Key('card-pin-error')), findsNothing);

      app.error = 'wrong PIN';
      await tester.enterText(find.byKey(const Key('card-pin')), '111111');
      await tester.pumpAndSettle();
      expect(find.text('wrong PIN'), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(const Key('card-pin'))).controller!.text, isEmpty);

      app.answer = true;
      await tester.enterText(find.byKey(const Key('card-pin')), '048291');
      await tester.pumpAndSettle();
      expect(find.byType(CardSignInScreen), findsNothing);
    });

    testWidgets('the first time: phone and a new PIN, then that PIN signs in without a second scan', (tester) async {
      await open(tester);
      await card(tester, CardState.fresh);
      expect(find.byType(TextField), findsNWidgets(3));
      await tester.enterText(find.widgetWithText(TextField, JovxCardClaimStrings.phoneLabel), '0912345678');
      await tester.enterText(find.widgetWithText(TextField, JovxCardClaimStrings.pinLabel), '048291');
      await tester.enterText(find.widgetWithText(TextField, JovxCardClaimStrings.pinConfirmLabel), '048291');
      await tester.ensureVisible(find.text(JovxCardClaimStrings.submit));
      await tester.tap(find.text(JovxCardClaimStrings.submit));
      await tester.pumpAndSettle();
      expect(find.text(JovxCardClaimStrings.doneHeading), findsOneWidget);
      expect(app.tried, isEmpty);

      await tester.enterText(find.byKey(const Key('card-pin')), '048291');
      await tester.pumpAndSettle();
      expect(app.tried, ['$_code/048291']);
      expect(repository.asked, [_code]);
    });

    testWidgets('a suspended card leads to the phone sign-in', (tester) async {
      await open(tester);
      await card(tester, CardState.suspended);
      expect(find.text(JovxCardClaimStrings.suspendedUsePhone), findsOneWidget);
      await tester.tap(find.text(JovxCardClaimStrings.usePhone));
      await tester.pumpAndSettle();
      expect(app.usePhone, isTrue);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('every step fits 320 wide at x$scale', (tester) async {
        repository.answer = () async => const CardClaimResult(recoveryCode: 'RC-AAAA-BBBB-CCCC-DDDD');
        await open(tester, scale: scale);
        expect(tester.takeException(), isNull);
        for (final state in [CardState.unknown, CardState.suspended, CardState.activated, CardState.fresh]) {
          await card(tester, state);
          expect(tester.takeException(), isNull, reason: state.name);
          if (state != CardState.fresh) {
            controller.enterCodeManually();
            await tester.pumpAndSettle();
          }
        }
        await controller.submit(phone: '', pin: '', pinConfirmation: '');
        await tester.pump();
        expect(tester.takeException(), isNull);
        await controller.submit(phone: '0912345678', pin: '048291', pinConfirmation: '048291');
        await tester.pumpAndSettle();
        expect(find.text('RC-AAAA-BBBB-CCCC-DDDD', skipOffstage: false), findsOneWidget);
        expect(tester.takeException(), isNull);
        controller.recoverySaved();
        await tester.pumpAndSettle();
        expect(find.text(JovxCardClaimStrings.doneHeading), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}

class _Memory implements CardMemory {
  final cards = <String>{};
  @override
  Future<bool> knows(String cardCode) async => cards.contains(cardCode);
  @override
  Future<void> remember(String cardCode) async => cards.add(cardCode);
  @override
  Future<void> forget(String cardCode) async => cards.remove(cardCode);
}

/// Only the card sign-in of the app's state.
class _App extends JovxController {
  final tried = <String>[];
  bool answer = true;
  bool? usePhone;

  @override
  Future<bool> cardLogin(String cardCode, String pin) async {
    tried.add('$cardCode/$pin');
    return answer;
  }
}
