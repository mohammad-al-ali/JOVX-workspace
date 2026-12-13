import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_auth_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_auth_repository.dart';

import '_partner_test_support.dart';

ResponseBody _session(String role, {String refresh = ''}) => jsonBody(200, {
      'ok': true,
      'account': {'id': '7b0c2f4e-3d2a-4a53-9c1e-5a8d0d6f1a11', 'role': role},
      'session': {
        'access_token': 'access-1',
        'refresh_token': refresh.isEmpty ? springRefresh('new') : refresh,
        'expires_at': 1900000000,
      },
    });

void main() {
  late PartnerSessions sessions;
  late FakeServer server;
  late ApiPartnerAuthRepository repository;

  void serve(ResponseBody Function(RequestOptions) respond) {
    server = FakeServer(respond);
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    repository = ApiPartnerAuthRepository(api: JovxApi(dio), sessions: sessions);
  }

  setUp(() => sessions = PartnerSessions());

  Future<PartnerLoginFailure> failure() async {
    try {
      await repository.login(phone: '0911111111', pin: '048291');
    } on PartnerLoginFailure catch (e) {
      return e;
    }
    fail('expected a PartnerLoginFailure');
  }

  test('an owner signs in with phone and PIN and the session goes to the partner slot', () async {
    serve((_) => _session('PARTNER'));
    await repository.login(phone: '0911111111', pin: '048291');

    expect(server.calls, ['POST /api/v1/auth/login']);
    expect(server.bodies.single, {'username': '0911111111', 'password': '048291'});
    expect(sessions.stored?.accessToken, 'access-1');
    expect(sessions.stored?.refreshToken, springRefresh('new'));
    expect(sessions.stored?.expiresAt, 1900000000);
  });

  test('a partner employee signs in too', () async {
    serve((_) => _session('PARTNER_EMPLOYEE'));
    await repository.login(phone: '0911111111', pin: '048291');
    expect(sessions.stored, isNotNull);
  });

  test('a first sign-in is a normal one: no forced PIN change is asked for', () async {
    serve((_) => _session('PARTNER'));
    await repository.login(phone: '0911111111', pin: '048291');
    expect(server.calls, ['POST /api/v1/auth/login'], reason: 'one call, no setup-token or PIN change step');
  });

  test('a member, family or staff account is ended on the server and never stored', () async {
    for (final role in ['MEMBER', 'FAMILY_MEMBER', 'ADMIN']) {
      serve((o) => o.path.endsWith('/logout') ? jsonBody(204, {}) : _session(role));
      expect((await failure()).reason, PartnerLoginFailureReason.notAPartner, reason: role);
      expect(sessions.stored, isNull, reason: role);
      expect(server.calls, ['POST /api/v1/auth/login', 'POST /api/v1/auth/logout'], reason: role);
      expect(server.bodies.last, {'refresh_token': springRefresh('new')});
    }
  });

  test('wrong credentials and malformed input are one indistinguishable failure', () async {
    serve((_) => jsonBody(401, {'code': 'INVALID_CREDENTIALS', 'status': 401}));
    expect((await failure()).reason, PartnerLoginFailureReason.invalidCredentials);
    for (final code in ['INVALID_REQUEST', 'INVALID_PHONE_NUMBER']) {
      serve((_) => jsonBody(400, {'code': code, 'status': 400}));
      expect((await failure()).reason, PartnerLoginFailureReason.invalidCredentials, reason: code);
    }
    expect(sessions.stored, isNull);
  });

  test('locked, rate limited, network and unknown answers are told apart', () async {
    serve((_) => jsonBody(423, {'code': 'ACCOUNT_LOCKED', 'status': 423}, headers: {'retry-after': ['600']}));
    final locked = await failure();
    expect(locked.reason, PartnerLoginFailureReason.locked);
    expect(locked.retryAfter, const Duration(seconds: 600));
    serve((_) => jsonBody(429, {'code': 'RATE_LIMITED', 'status': 429}));
    expect((await failure()).reason, PartnerLoginFailureReason.rateLimited);
    serve((_) => jsonBody(503, {'code': 'SERVICE_UNAVAILABLE', 'status': 503}));
    expect((await failure()).reason, PartnerLoginFailureReason.unknown);
    serve((_) => throw DioException(requestOptions: RequestOptions(path: '/x'), type: DioExceptionType.connectionError));
    expect((await failure()).reason, PartnerLoginFailureReason.network);
  });

  test('a sign-out while the request is in flight discards the new session', () async {
    serve((o) => o.path.endsWith('/logout') ? jsonBody(204, {}) : _session('PARTNER'));
    final slow = _RacingSessions()..generationAtWrite = 5;
    repository = ApiPartnerAuthRepository(api: JovxApi(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server), sessions: slow);
    try {
      await repository.login(phone: '0911111111', pin: '048291');
      fail('expected a failure');
    } on PartnerLoginFailure catch (e) {
      expect(e.reason, PartnerLoginFailureReason.sessionChanged);
    }
    expect(server.calls.last, 'POST /api/v1/auth/logout');
  });

  test('signing in over another stored session revokes the previous one', () async {
    sessions.stored = StoredSession(accessToken: 'old', refreshToken: springRefresh('previous'));
    serve((_) => _session('PARTNER'));
    await repository.login(phone: '0911111111', pin: '048291');
    await pumpEventQueue();
    expect(server.calls, ['POST /api/v1/auth/login', 'POST /api/v1/auth/logout']);
    expect(server.bodies.last, {'refresh_token': springRefresh('previous')});
    expect(sessions.stored?.accessToken, 'access-1');
  });

  test('logout revokes a Spring session on the server and clears the slot', () async {
    sessions.stored = StoredSession(accessToken: 'a', refreshToken: springRefresh('mine'));
    serve((_) => jsonBody(204, {}));
    await repository.logout();
    expect(server.calls, ['POST /api/v1/auth/logout']);
    expect(server.bodies.single, {'refresh_token': springRefresh('mine')});
    expect(sessions.stored, isNull);
  });

  test('logout never sends a legacy session to the Spring server, and works offline', () async {
    sessions.stored = const StoredSession(accessToken: 'supabase-jwt', refreshToken: 'opaque');
    serve((_) => jsonBody(500, {}));
    await repository.logout();
    expect(server.calls, isEmpty);
    expect(sessions.stored, isNull);

    sessions.stored = StoredSession(accessToken: 'a', refreshToken: springRefresh('mine'));
    serve((_) => throw DioException(requestOptions: RequestOptions(path: '/x'), type: DioExceptionType.connectionError));
    await repository.logout();
    expect(sessions.stored, isNull);
  });
}

/// A slot whose generation moves while the session is being written (a sign-out in between).
class _RacingSessions extends PartnerSessions {
  int generationAtWrite = 0;
  @override
  Future<void> writePartner(StoredSession session, {int? expectedGeneration}) async {
    generation = generationAtWrite;
  }
}
