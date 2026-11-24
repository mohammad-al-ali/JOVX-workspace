import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/card/data/card_repository.dart';

void main() {
  const wrapped = 'https://example.invalid/card?code=JVXC-ABC123';
  const ready = {'card_state': 'ready', 'needs_profile': true, 'first_time': true};
  CardRepository repo(http.Response Function(Map<String, dynamic>) reply) =>
    CardRepository(api: JovxApi(client: MockClient((r) async =>
      reply(jsonDecode(r.body) as Map<String, dynamic>))));
  http.Response response(int status, Map<String, dynamic> body) =>
    http.Response(jsonEncode(body), status);
  test('physical registration uses the exact scanned token', () async {
    final c = await repo((body) {
      expect(body['card_token'], wrapped);
      return response(200, ready);
    }).checkRaw(wrapped);
    expect(c.readyForActivation, isTrue);
    expect(c.credential.cardToken, wrapped);
  });
  test('older linked QR falls back only after unknown physical token', () async {
    final bodies = <Map<String, dynamic>>[];
    final c = await repo((body) {
      bodies.add(body);
      return bodies.length == 1 ? response(404, {'error':'UNKNOWN_CARD'})
        : response(200, ready);
    }).checkRaw(wrapped);
    expect(bodies.length, 2);
    expect(bodies.last['card_code'], 'JVXC-ABC123');
    expect(c.credential.cardCode, 'JVXC-ABC123');
  });
  test('blocked physical token cannot fall back to a public code', () async {
    var requests = 0;
    await expectLater(repo((body) {
      requests++;
      return response(403, {'error':'CARD_BLOCKED'});
    }).checkRaw(wrapped), throwsA(isA<JovxApiException>()));
    expect(requests, 1);
  });
}
