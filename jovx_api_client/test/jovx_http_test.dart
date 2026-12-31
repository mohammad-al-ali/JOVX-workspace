import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:test/test.dart';

class _MemoryTokens implements TokenStore {
  _MemoryTokens(this.value);
  AuthTokens? value;
  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

/// Answers by path; records the calls it saw.
class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final calls = <String>[];
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(options);
    calls.add('${options.method} ${options.path} ${options.headers['Authorization'] ?? '-'}');
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body, {Map<String, List<String>>? headers}) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        ...?headers,
      },
    );

void main() {
  test('answers reach the generated models without null-valued keys', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    final server = _FakeServer((o) => _json(200, {
          'purchases': 1,
          'totalSavings': 400,
          'items': [
            {'id': 's1', 'grossAmount': 4000, 'discountAmount': 400, 'status': 'COMPLETED', 'cancelledAt': null, 'cancellation': null},
          ],
        }));
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens)..httpClientAdapter = server;
    final purchases = await JovxApi(dio).salesController.purchases();
    expect(purchases.totalSavings, 400);
    expect(purchases.items!.single.cancelledAt, isNull);
    expect(purchases.items!.single.discountAmount, 400);

    final raw = await dio.get<dynamic>('/api/v1/anything');
    expect((raw.data as Map)['items'], [
      {'id': 's1', 'grossAmount': 4000, 'discountAmount': 400, 'status': 'COMPLETED'},
    ]);
  });

  test('refreshes once on 401 and retries with the new token', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    final server = _FakeServer((o) {
      if (o.path == '/api/v1/auth/refresh') {
        return _json(200, {'ok': true, 'session': {'access_token': 'new', 'refresh_token': 'r2'}});
      }
      return o.headers['Authorization'] == 'Bearer new'
          ? _json(200, {'hello': 'world'})
          : _json(401, {'code': 'INVALID_TOKEN', 'status': 401});
    });
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens);
    dio.httpClientAdapter = server;
    final response = await dio.get<dynamic>('/api/v1/member/me');
    expect(response.data, {'hello': 'world'});
    expect((await tokens.read())!.accessToken, 'new');
    expect(server.calls.where((c) => c.contains('/member/me')).length, 2);
  });

  test('signing in with a card carries no session, and its wrong PIN ends none', () async {
    for (final path in ['/api/v1/member/card-state', '/api/v1/member/card-login']) {
      final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
      final server = _FakeServer((o) {
        expect(o.headers.containsKey('Authorization'), isFalse);
        return _json(401, {'code': 'INVALID_CREDENTIALS', 'status': 401});
      });
      final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens);
      dio.httpClientAdapter = server;
      await expectLater(dio.post<dynamic>(path), throwsA(isA<DioException>()));
      expect(server.calls.length, 1);
      expect((await tokens.read())!.accessToken, 'old');
    }
  });

  test('concurrent 401s share a single refresh', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    final server = _FakeServer((o) {
      if (o.path == '/api/v1/auth/refresh') {
        return _json(200, {'session': {'access_token': 'new', 'refresh_token': 'r2'}});
      }
      return o.headers['Authorization'] == 'Bearer new' ? _json(200, {}) : _json(401, {'code': 'INVALID_TOKEN', 'status': 401});
    });
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens)..httpClientAdapter = server;
    await Future.wait([dio.get<dynamic>('/api/v1/a'), dio.get<dynamic>('/api/v1/b'), dio.get<dynamic>('/api/v1/c')]);
    expect(server.calls.where((c) => c.contains('/auth/refresh')).length, 1);
  });

  test('clears tokens and signals expiry when refresh fails', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    var expired = 0;
    final dio = createJovxDio(
      baseUrl: 'http://127.0.0.1:1', // refresh cannot succeed
      tokens: tokens,
      onSessionExpired: () => expired++,
    );
    dio.httpClientAdapter = _FakeServer((_) => _json(401, {'code': 'INVALID_TOKEN', 'status': 401}));
    await expectLater(
      dio.get<dynamic>('/api/v1/member/me'),
      throwsA(isA<DioException>().having((e) => e.error, 'error', isA<ApiFailure>())),
    );
    expect(await tokens.read(), isNull);
    expect(expired, 1);
  });

  test('a refresh that gets no answer keeps the session', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    var expired = 0;
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens, onSessionExpired: () => expired++);
    dio.httpClientAdapter = _FakeServer((o) {
      if (o.path == '/api/v1/auth/refresh') {
        throw DioException.connectionError(requestOptions: o, reason: 'offline');
      }
      return _json(401, {'code': 'INVALID_TOKEN', 'status': 401});
    });
    await expectLater(dio.get<dynamic>('/api/v1/member/me'), throwsA(isA<DioException>()));
    expect((await tokens.read())!.refreshToken, 'r1');
    expect(expired, 0);
  });

  test('a server fault during refresh keeps the session', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    var expired = 0;
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens, onSessionExpired: () => expired++);
    dio.httpClientAdapter = _FakeServer((o) => o.path == '/api/v1/auth/refresh'
        ? _json(503, {'code': 'AUTH_UNAVAILABLE', 'status': 503})
        : _json(401, {'code': 'INVALID_TOKEN', 'status': 401}));
    await expectLater(dio.get<dynamic>('/api/v1/member/me'), throwsA(isA<DioException>()));
    expect((await tokens.read())!.refreshToken, 'r1');
    expect(expired, 0);
  });

  for (final status in [400, 403, 404, 429, 500, 502]) {
    test('a $status from the refresh endpoint keeps the session', () async {
      final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
      var expired = 0;
      final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens, onSessionExpired: () => expired++);
      dio.httpClientAdapter = _FakeServer((o) => o.path == '/api/v1/auth/refresh'
          ? _json(status, {'code': 'HTTP_$status', 'status': status})
          : _json(401, {'code': 'INVALID_TOKEN', 'status': 401}));
      await expectLater(
        dio.get<dynamic>('/api/v1/member/me'),
        throwsA(isA<DioException>().having((e) => (e.error as ApiFailure).status, 'status', 401)),
      );
      expect((await tokens.read())!.refreshToken, 'r1');
      expect(expired, 0);
    });
  }

  test('a 200 refresh answer with an unexpected body keeps the session', () async {
    for (final body in <Object>[
      {'ok': true},
      {'session': {'access_token': 'new'}},
      ['not', 'an', 'object'],
    ]) {
      final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
      var expired = 0;
      final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens, onSessionExpired: () => expired++);
      dio.httpClientAdapter = _FakeServer((o) => o.path == '/api/v1/auth/refresh'
          ? _json(200, body)
          : _json(401, {'code': 'INVALID_TOKEN', 'status': 401}));
      await expectLater(dio.get<dynamic>('/api/v1/member/me'), throwsA(isA<DioException>()));
      expect((await tokens.read())!.refreshToken, 'r1', reason: '$body');
      expect(expired, 0, reason: '$body');
    }
  });

  test('the refresh call has the same timeouts as every other call and follows no redirect', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    final server = _FakeServer((o) => o.path == '/api/v1/auth/refresh'
        ? _json(200, {'session': {'access_token': 'new', 'refresh_token': 'r2'}})
        : o.headers['Authorization'] == 'Bearer new'
            ? _json(200, {})
            : _json(401, {'code': 'INVALID_TOKEN', 'status': 401}));
    final dio = createJovxDio(
      baseUrl: 'http://test',
      tokens: tokens,
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 9),
    )..httpClientAdapter = server;
    await dio.get<dynamic>('/api/v1/member/me');

    final refresh = server.requests.singleWhere((o) => o.path == '/api/v1/auth/refresh');
    expect(refresh.connectTimeout, const Duration(seconds: 4));
    expect(refresh.receiveTimeout, const Duration(seconds: 9));
    expect(refresh.followRedirects, isFalse);
    expect(server.requests.every((o) => !o.followRedirects), isTrue);
  });

  test('a 302 is not followed, for an API call or for the refresh', () async {
    final seen = <String>[];
    final http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => http.close(force: true));
    http.listen((request) async {
      seen.add('${request.method} ${request.uri.path}');
      await request.drain<void>();
      final response = request.response;
      switch (request.uri.path) {
        case '/api/v1/public/moved' || '/api/v1/auth/refresh':
          response
            ..statusCode = 302
            ..headers.set(HttpHeaders.locationHeader, '/elsewhere');
        case '/elsewhere':
          response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write('{"session":{"access_token":"stolen","refresh_token":"stolen"}}');
        default:
          response
            ..statusCode = 401
            ..headers.contentType = ContentType.json
            ..write('{"code":"INVALID_TOKEN","status":401}');
      }
      await response.close();
    });

    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    var expired = 0;
    final dio = createJovxDio(
      baseUrl: 'http://127.0.0.1:${http.port}',
      tokens: tokens,
      onSessionExpired: () => expired++,
    );
    addTearDown(dio.close);

    await expectLater(
      dio.get<dynamic>('/api/v1/public/moved'),
      throwsA(isA<DioException>().having((e) => (e.error as ApiFailure).status, 'status', 302)),
    );
    // The API call is refused (401) and its refresh is redirected: nothing follows it, the session stays.
    await expectLater(dio.get<dynamic>('/api/v1/member/me'), throwsA(isA<DioException>()));

    expect(seen, ['GET /api/v1/public/moved', 'GET /api/v1/member/me', 'POST /api/v1/auth/refresh']);
    expect((await tokens.read())!.refreshToken, 'r1');
    expect(expired, 0);
  });

  test('a refresh that finishes after sign-out does not restore the session', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    var expired = 0;
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens, onSessionExpired: () => expired++);
    dio.httpClientAdapter = _FakeServer((o) {
      if (o.path == '/api/v1/auth/refresh') {
        tokens.value = null; // the user signs out while the refresh is in flight
        return _json(200, {'session': {'access_token': 'new', 'refresh_token': 'r2'}});
      }
      return _json(401, {'code': 'INVALID_TOKEN', 'status': 401});
    });
    await expectLater(dio.get<dynamic>('/api/v1/member/me'), throwsA(isA<DioException>()));
    expect(await tokens.read(), isNull);
    expect(expired, 0);
  });

  test('a rejected refresh does not sign out a newer session', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    var expired = 0;
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens, onSessionExpired: () => expired++);
    dio.httpClientAdapter = _FakeServer((o) {
      if (o.path == '/api/v1/auth/refresh') {
        tokens.value = const AuthTokens(accessToken: 'other', refreshToken: 'r9'); // signed in again meanwhile
      }
      return _json(401, {'code': 'INVALID_TOKEN', 'status': 401});
    });
    await expectLater(dio.get<dynamic>('/api/v1/member/me'), throwsA(isA<DioException>()));
    expect((await tokens.read())!.refreshToken, 'r9');
    expect(expired, 0);
  });

  test('maps the server error body and Retry-After to ApiFailure', () async {
    final tokens = _MemoryTokens(null);
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens);
    dio.httpClientAdapter = _FakeServer((_) => _json(429, {'code': 'TOO_MANY_ATTEMPTS', 'status': 429}, headers: {
          'retry-after': ['30'],
        }));
    try {
      await dio.post<dynamic>('/api/v1/auth/login', data: {'username': 'x', 'password': 'y'});
      fail('expected a failure');
    } on DioException catch (e) {
      final failure = e.error as ApiFailure;
      expect(failure.code, 'TOO_MANY_ATTEMPTS');
      expect(failure.status, 429);
      expect(failure.retryAfter, const Duration(seconds: 30));
    }
  });

  test('public paths never carry a bearer token', () async {
    final tokens = _MemoryTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    final server = _FakeServer((_) => _json(200, {}));
    final dio = createJovxDio(baseUrl: 'http://test', tokens: tokens)..httpClientAdapter = server;
    await dio.get<dynamic>('/api/v1/public/products');
    await dio.get<dynamic>('/api/v1/member/me');
    expect(server.calls, ['GET /api/v1/public/products -', 'GET /api/v1/member/me Bearer a']);
  });
}
