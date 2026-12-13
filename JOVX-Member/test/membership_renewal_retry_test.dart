import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_models.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_repository.dart';

class TestSessions extends Fake implements SessionStore {
  @override
  Future<StoredSession?> readMember() async => const StoredSession(accessToken: 'fixture', refreshToken: 'fixture');
}

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

/// The Spring server: fails while [fail] is set, and records every body.
class _Server implements HttpClientAdapter {
  bool fail = true;
  final bodies = <Map<String, dynamic>>[];
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancel) async {
    paths.add(options.path);
    final data = options.data;
    bodies.add(Map<String, dynamic>.from(data is String ? jsonDecode(data) as Map : data as Map));
    if (fail) throw DioException.connectionTimeout(timeout: const Duration(seconds: 1), requestOptions: options);
    return ResponseBody.fromString(jsonEncode({
      'id': 'r-1', 'status': 'PENDING', 'planName': 'سنوية', 'priceAmount': 190000, 'currency': 'SYP',
      'durationMonths': 6, 'previousExpiresAt': '2026-11-15T10:00:00Z', 'requestedAt': '2026-12-13T10:00:00Z',
      'reviewedAt': null, 'reviewNote': null, 'newExpiresAt': null,
    }), 200, headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

RenewalQuote _quote(DateTime expiresAt) => RenewalQuote(
      planName: 'سنوية', priceAmount: 190000, currency: 'SYP', durationMonths: 6, expiresAt: expiresAt,
      previewExpiresAt: expiresAt.add(const Duration(days: 182)), canRequest: true);

RenewalRepository _repository(_Server server) {
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;
  return RenewalRepository(sessions: TestSessions(), springApi: spring.JovxApi(dio));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a lost answer keeps a durable key; a new repository retries that exact request', () async {
    SharedPreferences.setMockInitialValues({});
    final server = _Server();
    final quote = _quote(DateTime.utc(2026, 11, 15, 10));
    await expectLater(_repository(server).request(quote), throwsA(isA<JovxApiException>()));
    server.fail = false;
    final request = await _repository(server).request(quote);

    expect(request.status, RenewalRequestStatus.pending);
    expect(server.paths.last, '/api/v1/member/renewal-requests');
    expect(server.bodies[0]['clientKey'], server.bodies.last['clientKey']);
    expect(server.bodies.last['expectedPriceAmount'], 190000);
    expect(DateTime.parse(server.bodies.last['expectedExpiresAt'] as String), DateTime.utc(2026, 11, 15, 10));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith('jovx_renewal_request_')), isEmpty);
  });

  test('a renewal of another term gets its own key', () async {
    SharedPreferences.setMockInitialValues({});
    final server = _Server();
    for (final expires in [DateTime.utc(2026, 11, 15, 10), DateTime.utc(2027, 5, 15, 10)]) {
      await expectLater(_repository(server).request(_quote(expires)), throwsA(isA<JovxApiException>()));
    }
    expect(server.bodies[0]['clientKey'], isNot(server.bodies.last['clientKey']));
  });
}
