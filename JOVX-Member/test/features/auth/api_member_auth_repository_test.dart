import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/auth/data/api_member_auth_repository.dart';
import 'package:jovx_flutter_clean/features/auth/domain/member_auth_repository.dart';

/// Refresh tokens in the shape the Spring API issues (`r1.` + 43 base64url characters).
String _refresh(String tag) => 'r1.${tag.padRight(43, 'A')}';
final _previousRefresh = _refresh('previous');
final _newRefresh = _refresh('new');

class _Sessions extends SessionStore {
  StoredSession? stored;
  int generation = 0;
  StoredSession? storedPartner;
  int partnerGen = 0;

  /// Runs while the session is being written, to simulate a sign-out in between.
  void Function()? duringWrite;

  @override
  StoredSession? get currentMember => stored;
  @override
  int get memberGeneration => generation;
  @override
  StoredSession? get currentPartner => storedPartner;
  @override
  int get partnerGeneration => partnerGen;
  @override
  Future<StoredSession?> readPartner() async => storedPartner;
  @override
  Future<void> writePartner(StoredSession session, {int? expectedGeneration}) async {
    if (expectedGeneration != null && expectedGeneration != partnerGen) return;
    storedPartner = session;
  }
  @override
  Future<StoredSession?> readMember() async => stored;
  @override
  Future<void> writeMember(StoredSession session, {int? expectedGeneration}) async {
    duringWrite?.call();
    if (expectedGeneration != null && expectedGeneration != generation) return;
    stored = session;
  }
}

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  ResponseBody Function(RequestOptions) respond;
  final calls = <String>[];
  final bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add('${options.method} ${options.path}');
    bodies.add(options.data is String ? jsonDecode(options.data as String) : options.data);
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

ResponseBody _session(String role) => _json(200, {
      'ok': true,
      'account': {'id': '7b0c2f4e-3d2a-4a53-9c1e-5a8d0d6f1a11', 'role': role},
      'session': {'access_token': 'access-1', 'refresh_token': _newRefresh, 'expires_at': 1900000000},
    });

void main() {
  late _Sessions sessions;
  late _Server server;
  late ApiMemberAuthRepository repository;

  void serve(ResponseBody Function(RequestOptions) respond) {
    server = _Server(respond);
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    repository = ApiMemberAuthRepository(api: JovxApi(dio), sessions: sessions);
  }

  setUp(() => sessions = _Sessions());

  Future<LoginFailure> failure() async {
    try {
      await repository.login(identifier: 'JVX-000042', pin: '048291');
    } on LoginFailure catch (e) {
      return e;
    }
    fail('expected a LoginFailure');
  }

  test('login sends the identifier and PIN and stores the member session', () async {
    serve((_) => _session('MEMBER'));
    await repository.login(identifier: 'JVX-000042', pin: '048291');

    expect(server.calls, ['POST /api/v1/auth/login']);
    expect(server.bodies.single, {'username': 'JVX-000042', 'password': '048291'});
    expect(sessions.stored?.accessToken, 'access-1');
    expect(sessions.stored?.refreshToken, _newRefresh);
    expect(sessions.stored?.expiresAt, 1900000000);
  });

  test('a partner signs in with the same call and is stored in the partner slot, not the member one', () async {
    for (final role in ['PARTNER', 'PARTNER_EMPLOYEE']) {
      sessions.storedPartner = null;
      serve((_) => _session(role));

      expect(await repository.login(identifier: '0911111111', pin: '048291'), SignedInAccount.partner, reason: role);
      expect(sessions.stored, isNull);
      expect(sessions.storedPartner?.refreshToken, _newRefresh);
      expect(server.calls, ['POST /api/v1/auth/login']);
    }
  });

  test('a card holder signs in as a member', () async {
    serve((_) => _session('MEMBER'));

    expect(await repository.login(identifier: 'JVX-000042', pin: '048291'), SignedInAccount.member);
    expect(sessions.storedPartner, isNull);
  });

  test('a family member signs in with the same call and is stored in the member slot', () async {
    serve((_) => _session('FAMILY_MEMBER'));

    expect(await repository.login(identifier: '0911111111', pin: '048291'), SignedInAccount.member);
    expect(sessions.stored?.refreshToken, _newRefresh);
    expect(sessions.storedPartner, isNull);
    expect(server.calls, ['POST /api/v1/auth/login']);
  });

  test('a staff account is signed out on the server and never stored, without saying what it was', () async {
    serve((o) => o.path.endsWith('/logout') ? _json(204, {}) : _session('ADMIN'));

    expect((await failure()).reason, LoginFailureReason.notAMember);
    expect(sessions.stored, isNull);
    expect(sessions.storedPartner, isNull);
    expect(server.calls, ['POST /api/v1/auth/login', 'POST /api/v1/auth/logout']);
    expect(server.bodies.last, {'refresh_token': _newRefresh});
  });

  test('wrong credentials and malformed input are one indistinguishable failure', () async {
    serve((_) => _json(401, {'code': 'INVALID_CREDENTIALS', 'status': 401}));
    expect((await failure()).reason, LoginFailureReason.invalidCredentials);
    for (final code in ['INVALID_REQUEST', 'INVALID_PHONE_NUMBER']) {
      serve((_) => _json(400, {'code': code, 'status': 400}));
      expect((await failure()).reason, LoginFailureReason.invalidCredentials, reason: code);
    }
    expect(sessions.stored, isNull);
  });

  test('a 400 that is not a validation failure is not reported as wrong credentials', () async {
    serve((_) => _json(400, {'code': 'SOMETHING_ELSE', 'status': 400}));
    expect((await failure()).reason, LoginFailureReason.unknown);
    // A proxy answering without the API's error body.
    serve((_) => ResponseBody.fromString('<html>Bad Request</html>', 400));
    expect((await failure()).reason, LoginFailureReason.unknown);
    serve((_) => _json(503, {'code': 'SERVICE_UNAVAILABLE', 'status': 503}));
    expect((await failure()).reason, LoginFailureReason.unknown);
  });

  test('the server code decides, the status is only a fallback', () async {
    serve((_) => _json(401, {'status': 401}));
    expect((await failure()).reason, LoginFailureReason.invalidCredentials);
    serve((_) => _json(423, {'status': 423}));
    expect((await failure()).reason, LoginFailureReason.locked);
    serve((_) => _json(429, {'status': 429}));
    expect((await failure()).reason, LoginFailureReason.rateLimited);
  });

  test('signing in over another stored session revokes the previous one, after the new one is stored', () async {
    sessions.stored = StoredSession(accessToken: 'access-0', refreshToken: _previousRefresh);
    StoredSession? storedAtRevoke;
    serve((o) {
      if (!o.path.endsWith('/logout')) return _session('MEMBER');
      storedAtRevoke = sessions.stored;
      return _json(204, {});
    });

    await repository.login(identifier: 'JVX-000042', pin: '048291');
    await pumpEventQueue();

    expect(server.calls, ['POST /api/v1/auth/login', 'POST /api/v1/auth/logout']);
    expect(server.bodies.last, {'refresh_token': _previousRefresh});
    expect(storedAtRevoke?.refreshToken, _newRefresh);
    expect(sessions.stored?.refreshToken, _newRefresh);
  });

  test('a failing revoke of the previous session does not fail the sign-in', () async {
    sessions.stored = StoredSession(accessToken: 'access-0', refreshToken: _previousRefresh);
    serve((o) => o.path.endsWith('/logout') ? _json(401, {'code': 'INVALID_CREDENTIALS', 'status': 401}) : _session('MEMBER'));

    await repository.login(identifier: 'JVX-000042', pin: '048291');
    await pumpEventQueue();
    expect(sessions.stored?.refreshToken, _newRefresh);
  });

  test('the new session is never revoked, and a legacy session is never sent to the server', () async {
    // Signing in again returns the same refresh token: nothing to revoke.
    sessions.stored = StoredSession(accessToken: 'access-1', refreshToken: _newRefresh);
    serve((_) => _session('MEMBER'));
    await repository.login(identifier: 'JVX-000042', pin: '048291');
    await pumpEventQueue();
    expect(server.calls, ['POST /api/v1/auth/login']);

    // A stored session the Spring API did not issue is replaced, not sent to the Spring server.
    sessions.stored = const StoredSession(accessToken: 'supabase-access', refreshToken: 'supabase-refresh');
    serve((_) => _session('MEMBER'));
    await repository.login(identifier: 'JVX-000042', pin: '048291');
    await pumpEventQueue();
    expect(server.calls, ['POST /api/v1/auth/login']);
    expect(sessions.stored?.refreshToken, _newRefresh);
  });

  test('a refused sign-in leaves the previous session stored and alive', () async {
    sessions.stored = StoredSession(accessToken: 'access-0', refreshToken: _previousRefresh);
    serve((o) => o.path.endsWith('/logout') ? _json(204, {}) : _session('ADMIN'));

    expect((await failure()).reason, LoginFailureReason.notAMember);
    await pumpEventQueue();
    expect(sessions.stored?.refreshToken, _previousRefresh);
    expect(server.bodies.last, {'refresh_token': _newRefresh});
    expect(server.calls.where((c) => c.endsWith('/logout')).length, 1);
  });

  test('lockout and rate limit carry the wait from Retry-After', () async {
    serve((_) => _json(423, {'code': 'ACCOUNT_LOCKED', 'status': 423}, headers: {
          'retry-after': ['900'],
        }));
    final locked = await failure();
    expect(locked.reason, LoginFailureReason.locked);
    expect(locked.retryAfter, const Duration(minutes: 15));

    serve((_) => _json(429, {'code': 'RATE_LIMITED', 'status': 429}, headers: {
          'retry-after': ['30'],
        }));
    final limited = await failure();
    expect(limited.reason, LoginFailureReason.rateLimited);
    expect(limited.retryAfter, const Duration(seconds: 30));
  });

  test('no answer from the server is a network failure', () async {
    serve((o) => throw DioException.connectionError(requestOptions: o, reason: 'offline'));
    expect((await failure()).reason, LoginFailureReason.network);
  });

  group('card sign-in', () {
    test('sends the card and the PIN and stores the member session', () async {
      serve((_) => _session('MEMBER'));
      expect(await repository.cardLogin(cardCode: 'QUJD+/==', pin: '048291'), SignedInAccount.member);
      expect(server.calls, ['POST /api/v1/member/card-login']);
      expect(server.bodies.single, {'cardCode': 'QUJD+/==', 'pin': '048291'});
      expect(sessions.stored?.accessToken, 'access-1');
    });

    test('a suspended card and a wrong PIN are told apart, and nothing is stored', () async {
      for (final (status, code, reason) in [
        (409, 'CARD_SUSPENDED', LoginFailureReason.cardSuspended),
        (401, 'INVALID_CREDENTIALS', LoginFailureReason.invalidCredentials),
        (423, 'ACCOUNT_LOCKED', LoginFailureReason.locked),
      ]) {
        serve((_) => _json(status, {'code': code, 'status': status}));
        await expectLater(
          repository.cardLogin(cardCode: 'QUJD', pin: '048291'),
          throwsA(isA<LoginFailure>().having((f) => f.reason, 'reason', reason)),
        );
      }
      expect(sessions.stored, isNull);
    });
  });

  test('a sign-out during login discards and revokes the new session', () async {
    serve((o) => o.path.endsWith('/logout') ? _json(204, {}) : _session('MEMBER'));
    sessions.duringWrite = () => sessions.generation++;

    expect((await failure()).reason, LoginFailureReason.sessionChanged);
    expect(sessions.stored, isNull);
    expect(server.calls.last, 'POST /api/v1/auth/logout');
  });

  test('logout revokes the stored refresh token and never throws', () async {
    sessions.stored = StoredSession(accessToken: 'a', refreshToken: _previousRefresh);
    serve((_) => _json(204, {}));
    await repository.logout();
    expect(server.calls, ['POST /api/v1/auth/logout']);
    expect(server.bodies.single, {'refresh_token': _previousRefresh});

    serve((o) => throw DioException.connectionError(requestOptions: o, reason: 'offline'));
    await repository.logout();

    sessions.stored = null;
    serve((_) => _json(204, {}));
    await repository.logout();
    expect(server.calls, isEmpty);

    // A session the Spring API did not issue is never sent to it.
    sessions.stored = const StoredSession(accessToken: 'supabase-access', refreshToken: 'supabase-refresh');
    await repository.logout();
    expect(server.calls, isEmpty);
  });

  group('family sign-in', () {
    Future<LoginFailure> familyFailure() async {
      try {
        await repository.familyLogin(phone: '0911111111', pin: '048291');
      } on LoginFailure catch (e) {
        return e;
      }
      fail('expected a LoginFailure');
    }

    test('sends the phone and PIN and stores the family account session', () async {
      serve((_) => _session('FAMILY_MEMBER'));
      await repository.familyLogin(phone: '0911111111', pin: '048291');

      expect(server.calls, ['POST /api/v1/auth/login']);
      expect(server.bodies.single, {'username': '0911111111', 'password': '048291'});
      expect(sessions.stored?.accessToken, 'access-1');
      expect(sessions.stored?.refreshToken, _newRefresh);
    });

    test('a card holder or partner account is signed out on the server and never stored', () async {
      for (final role in ['MEMBER', 'PARTNER', 'ADMIN']) {
        serve((o) => o.path.endsWith('/logout') ? _json(204, {}) : _session(role));

        expect((await familyFailure()).reason, LoginFailureReason.notAFamilyAccount, reason: role);
        expect(sessions.stored, isNull);
        expect(server.calls, ['POST /api/v1/auth/login', 'POST /api/v1/auth/logout']);
        expect(server.bodies.last, {'refresh_token': _newRefresh});
      }
    });

    test('failures are mapped as for the card holder', () async {
      serve((_) => _json(401, {'code': 'INVALID_CREDENTIALS', 'status': 401}));
      expect((await familyFailure()).reason, LoginFailureReason.invalidCredentials);
      serve((_) => _json(400, {'code': 'INVALID_PHONE_NUMBER', 'status': 400}));
      expect((await familyFailure()).reason, LoginFailureReason.invalidCredentials);
      serve((_) => _json(423, {'code': 'ACCOUNT_LOCKED', 'status': 423}, headers: {
            'retry-after': ['900'],
          }));
      final locked = await familyFailure();
      expect(locked.reason, LoginFailureReason.locked);
      expect(locked.retryAfter, const Duration(minutes: 15));
      serve((_) => _json(429, {'code': 'RATE_LIMITED', 'status': 429}));
      expect((await familyFailure()).reason, LoginFailureReason.rateLimited);
      serve((o) => throw DioException.connectionError(requestOptions: o, reason: 'offline'));
      expect((await familyFailure()).reason, LoginFailureReason.network);
      expect(sessions.stored, isNull);
    });

    test('replaces and revokes an earlier session, and a sign-out during it discards the new one', () async {
      sessions.stored = StoredSession(accessToken: 'access-0', refreshToken: _previousRefresh);
      serve((o) => o.path.endsWith('/logout') ? _json(204, {}) : _session('FAMILY_MEMBER'));
      await repository.familyLogin(phone: '0911111111', pin: '048291');
      await pumpEventQueue();
      expect(server.bodies.last, {'refresh_token': _previousRefresh});
      expect(sessions.stored?.refreshToken, _newRefresh);

      sessions.stored = null;
      sessions.duringWrite = () => sessions.generation++;
      serve((o) => o.path.endsWith('/logout') ? _json(204, {}) : _session('FAMILY_MEMBER'));
      expect((await familyFailure()).reason, LoginFailureReason.sessionChanged);
      expect(sessions.stored, isNull);
      expect(server.calls.last, 'POST /api/v1/auth/logout');
    });
  });
}
