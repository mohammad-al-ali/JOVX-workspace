import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_security_strings.dart';
import 'package:jovx_flutter_clean/features/account/data/api_member_pin_repository.dart';
import 'package:jovx_flutter_clean/features/account/domain/member_pin_repository.dart';
import 'package:jovx_flutter_clean/features/account/presentation/account_security_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/pin_change_controller.dart';
import 'package:jovx_flutter_clean/features/account/presentation/pin_change_fields.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object?) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async {
    requests.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(body == null ? '' : jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

(ApiMemberPinRepository, _Server) _api((int, Object?) Function(RequestOptions) answer) {
  final server = _Server(answer);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;
  return (ApiMemberPinRepository(api: spring.JovxApi(dio)), server);
}

class _Fake implements MemberPinRepository {
  final changes = <(String, String)>[];
  final resets = <(String, String, String)>[];
  final failures = <PinChangeFailure>[];

  @override
  Future<void> changePin({required String currentPin, required String newPin}) async {
    changes.add((currentPin, newPin));
    if (failures.isNotEmpty) throw PinChangeException(failures.removeAt(0));
  }

  @override
  Future<void> resetWithRecoveryCode({
    required String identifier,
    required String recoveryCode,
    required String newPin,
  }) async {
    resets.add((identifier, recoveryCode, newPin));
    if (failures.isNotEmpty) throw PinChangeException(failures.removeAt(0));
  }
}

Future<void> _open(WidgetTester tester, _Fake fake, {Future<void> Function()? onPinChanged}) async {
  await tester.pumpWidget(MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: AccountSecurityScreen(identifier: 'JVX-000001', pinRepository: fake, onPinChanged: onPinChanged),
    ),
  ));
  await tester.tap(find.byKey(const Key('security-change-pin')));
  await tester.pumpAndSettle();
}

void main() {
  group('repository', () {
    test('the change sends both PINs to the own-PIN route', () async {
      final (repository, server) = _api((_) => (204, null));
      await repository.changePin(currentPin: '048291', newPin: '135790');
      final sent = server.requests.single;
      expect(sent.method, 'PUT');
      expect(sent.path, '/api/v1/account/pin');
      expect(sent.data, {'currentPin': '048291', 'newPin': '135790'});
    });

    test('the reset sends the identifier, the code and the new PIN, and keeps nothing of the answer', () async {
      final (repository, server) = _api((_) => (200, {'recoveryCode': 'RC-ABCD-EFGH-JKMN'}));
      await repository.resetWithRecoveryCode(
        identifier: ' JVX-000001 ',
        recoveryCode: ' rc abcd efgh jkmn ',
        newPin: '135790',
      );
      final sent = server.requests.single;
      expect(sent.method, 'POST');
      expect(sent.path, '/api/v1/auth/pin-reset');
      expect(sent.data, {'username': 'JVX-000001', 'recoveryCode': 'rc abcd efgh jkmn', 'newPin': '135790'});
    });

    test('server refusals become reasons', () async {
      const cases = {
        (400, 'CURRENT_PIN_INCORRECT'): PinChangeFailure.currentPinIncorrect,
        (400, 'PIN_UNCHANGED'): PinChangeFailure.pinUnchanged,
        (400, 'INVALID_PIN'): PinChangeFailure.invalidPin,
        (400, 'INVALID_REQUEST'): PinChangeFailure.invalidPin,
        (400, 'INVALID_RECOVERY'): PinChangeFailure.invalidRecovery,
        (423, 'ACCOUNT_LOCKED'): PinChangeFailure.locked,
        (429, 'RATE_LIMITED'): PinChangeFailure.rateLimited,
        (503, 'RECOVERY_BUSY'): PinChangeFailure.busy,
        (401, 'INVALID_CREDENTIALS'): PinChangeFailure.sessionEnded,
        (500, 'SOMETHING_ELSE'): PinChangeFailure.unknown,
      };
      for (final MapEntry(key: (status, code), value: reason) in cases.entries) {
        final (repository, _) = _api((_) => (status, {'code': code, 'status': status}));
        await expectLater(
          repository.changePin(currentPin: '048291', newPin: '135790'),
          throwsA(isA<PinChangeException>().having((e) => e.reason, code, reason)),
        );
      }
    });
  });

  group('controller', () {
    test('a refusal is kept until the next attempt, which clears it', () async {
      final fake = _Fake()..failures.add(PinChangeFailure.currentPinIncorrect);
      final controller = PinChangeController(fake, identifier: 'JVX-000001');
      expect(await controller.changePin(currentPin: '000000', newPin: '135790'), isFalse);
      expect(controller.failure, PinChangeFailure.currentPinIncorrect);
      expect(await controller.changePin(currentPin: '048291', newPin: '135790'), isTrue);
      expect(controller.failure, isNull);
      expect(controller.busy, isFalse);
    });

    test('the reset is checked against the member the screen was opened for', () async {
      final fake = _Fake();
      final controller = PinChangeController(fake, identifier: 'JVX-000001');
      expect(await controller.resetWithRecoveryCode(recoveryCode: 'RC-ABCD-EFGH-JKMN', newPin: '135790'), isTrue);
      expect(fake.resets.single, ('JVX-000001', 'RC-ABCD-EFGH-JKMN', '135790'));
    });

    test('the new PIN is checked for shape before anything is sent', () {
      expect(checkNewPin('12345', '12345'), NewPinProblem.notSixDigits);
      expect(checkNewPin('135790', '135791'), NewPinProblem.mismatch);
      expect(checkNewPin('135790', '135790', currentPin: '135790'), NewPinProblem.sameAsCurrent);
      expect(checkNewPin('135790', '135790', currentPin: '048291'), isNull);
    });

    test('every refusal has a text', () {
      for (final failure in PinChangeFailure.values) {
        expect(pinChangeFailureText(failure), isNotEmpty);
      }
    });
  });

  group('screen', () {
    testWidgets('the security screen offers one PIN section and nothing about new recovery codes', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AccountSecurityScreen(identifier: 'JVX-000001')));
      expect(find.text(JovxSecurityStrings.changePinTitle), findsOneWidget);
      expect(find.textContaining('إنشاء رمز استرداد'), findsNothing);
      expect(find.textContaining('إعادة تعيين'), findsNothing);
    });

    testWidgets('changing asks for the old PIN, the new one and its confirmation, then leaves for sign-in',
        (tester) async {
      final fake = _Fake();
      var left = 0;
      await _open(tester, fake, onPinChanged: () async => left++);

      await tester.enterText(find.byKey(const Key('current-pin')), '048291');
      await tester.enterText(find.byKey(const Key('new-pin')), '135790');
      await tester.enterText(find.byKey(const Key('confirm-pin')), '135791');
      await tester.tap(find.byKey(const Key('change-pin-submit')));
      await tester.pumpAndSettle();
      expect(find.text(JovxSecurityStrings.pinMismatch), findsOneWidget);
      expect(fake.changes, isEmpty);

      await tester.enterText(find.byKey(const Key('confirm-pin')), '135790');
      await tester.tap(find.byKey(const Key('change-pin-submit')));
      await tester.pumpAndSettle();
      expect(fake.changes.single, ('048291', '135790'));
      expect(find.byKey(const Key('pin-changed')), findsOneWidget);
      expect(left, 0);
      await tester.tap(find.text(JovxSecurityStrings.ok));
      await tester.pumpAndSettle();
      expect(left, 1);
    });

    testWidgets('a wrong current PIN is shown and nothing leaves', (tester) async {
      final fake = _Fake()..failures.add(PinChangeFailure.currentPinIncorrect);
      var left = 0;
      await _open(tester, fake, onPinChanged: () async => left++);
      await tester.enterText(find.byKey(const Key('current-pin')), '000000');
      await tester.enterText(find.byKey(const Key('new-pin')), '135790');
      await tester.enterText(find.byKey(const Key('confirm-pin')), '135790');
      await tester.tap(find.byKey(const Key('change-pin-submit')));
      await tester.pumpAndSettle();
      expect(find.text(JovxSecurityStrings.currentPinIncorrect), findsOneWidget);
      expect(find.byKey(const Key('pin-changed')), findsNothing);
      expect(left, 0);
    });

    testWidgets('forgot PIN opens a dialog for the recovery code and a new PIN', (tester) async {
      final fake = _Fake()..failures.add(PinChangeFailure.invalidRecovery);
      var left = 0;
      await _open(tester, fake, onPinChanged: () async => left++);
      await tester.tap(find.byKey(const Key('forgot-pin')));
      await tester.pumpAndSettle();
      expect(find.text(JovxSecurityStrings.forgotTitle), findsOneWidget);

      await tester.enterText(find.byKey(const Key('forgot-recovery-code')), 'RC-WXYZ-2345-6789');
      await tester.enterText(find.byKey(const Key('forgot-new-pin')), '135790');
      await tester.enterText(find.byKey(const Key('forgot-confirm-pin')), '135790');
      await tester.tap(find.byKey(const Key('forgot-submit')));
      await tester.pumpAndSettle();
      expect(find.text(JovxSecurityStrings.invalidRecovery), findsOneWidget);

      await tester.enterText(find.byKey(const Key('forgot-recovery-code')), 'RC-ABCD-EFGH-JKMN');
      await tester.tap(find.byKey(const Key('forgot-submit')));
      await tester.pumpAndSettle();
      expect(fake.resets.last, ('JVX-000001', 'RC-ABCD-EFGH-JKMN', '135790'));
      expect(fake.changes, isEmpty);
      expect(find.textContaining(JovxSecurityStrings.resetDoneNote), findsOneWidget);
      await tester.tap(find.text(JovxSecurityStrings.ok));
      await tester.pumpAndSettle();
      expect(left, 1);
    });
  });
}
