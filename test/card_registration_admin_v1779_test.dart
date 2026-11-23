import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/card/data/card_repository.dart';

void main() {
  const ready = {
    'card_state': 'ready',
    'needs_profile': true,
    'first_time': true,
    'registration_source': 'admin',
  };
  CardRepository repo(http.Response Function(Map<String, dynamic>) reply) =>
      CardRepository(
        api: JovxApi(
          client: MockClient(
            (r) async => reply(jsonDecode(r.body) as Map<String, dynamic>),
          ),
        ),
      );
  http.Response ok(Object data) => http.Response(jsonEncode(data), 200);
  test('registered EAN-13 is checked unchanged for activation', () async {
    final result = await repo((body) {
      expect(body['action'], 'check');
      expect(body['card_token'], '1234567890123');
      return ok(ready);
    }).checkRaw('1234567890123');
    expect(result.readyForActivation, isTrue);
  });
  test('unregistered card fails instead of entering a request flow', () async {
    await expectLater(
      repo(
        (_) => http.Response(
          '{"error":"UNKNOWN_CARD","registration_source":"admin"}',
          404,
        ),
      ).checkRaw('1234567890123'),
      throwsA(
        isA<JovxApiException>().having((e) => e.code, 'code', 'UNKNOWN_CARD'),
      ),
    );
  });
  test('registered wrapped physical credential stays exact', () async {
    const raw = 'https://example.invalid/card?code=JVXC-ABC123';
    final result = await repo((body) {
      expect(body['card_token'], raw);
      return ok(ready);
    }).checkRaw(raw);
    expect(result.credential.cardToken, raw);
  });
  test(
    'registered legacy card in wrapper still falls back after unknown physical token',
    () async {
      final result = await repo(
        (body) => body.containsKey('card_token')
            ? http.Response('{"error":"UNKNOWN_CARD"}', 404)
            : ok({
                'card_state': 'active',
                'first_time': false,
                'member': {'member_number': 'JVX-TEST'},
              }),
      ).checkRaw('https://example.invalid/card?code=JVXC-ABC123');
      expect(result.memberNumber, 'JVX-TEST');
      expect(result.readyForActivation, isFalse);
    },
  );
  test(
    'registered-card activation carries PIN and profile without former request proof',
    () async {
      final repository = repo((body) {
        expect(body['action'], 'activate_new_card');
        expect(body['card_token'], '1234567890123');
        expect(body['pin'], '583729');
        expect(body.containsKey('request_id'), isFalse);
        expect(body.containsKey('request_secret'), isFalse);
        return ok({
          'member': {'member_number': 'JVX-NEW'},
          'recovery_code': 'RC-TEST',
        });
      });
      final completion = await repository.activateNewCard(
        credential: CardCredential.fromRaw('1234567890123'),
        fullName: 'Test Member',
        phone: '0912345678',
        pin: '583729',
      );
      expect(completion.memberNumber, 'JVX-NEW');
      expect(completion.hasRecoveryCode, isTrue);
    },
  );
}
