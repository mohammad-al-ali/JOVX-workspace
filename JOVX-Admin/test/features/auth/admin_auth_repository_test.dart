import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_admin_flutter/core/storage/admin_session_store.dart';
import 'package:jovx_admin_flutter/features/auth/data/admin_auth_repository.dart';

class _Tokens implements TokenStore {
  AuthTokens? value;
  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final calls = <String>[];
  final bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    calls.add('${options.method} ${options.path}');
    bodies.add(
      options.data is String ? jsonDecode(options.data as String) : options.data,
    );
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

ResponseBody _login(String role) => _json(200, {
  'ok': true,
  'account': {'id': 'staff-1', 'role': role},
  'session': {'access_token': 'access-1', 'refresh_token': 'refresh-1'},
});

void main() {
  late _Tokens tokens;
  late _Server server;
  late AdminSessionStore legacy;
  late ApiAdminAuthRepository repository;

  void serve(ResponseBody Function(RequestOptions) respond) {
    server = _Server(respond);
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = server;
    repository = ApiAdminAuthRepository(
      api: JovxApi(dio),
      tokens: tokens,
      legacy: legacy,
    );
  }

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    tokens = _Tokens();
    legacy = AdminSessionStore();
    await legacy.clear();
  });

  test('a super admin signs in and the tokens are kept', () async {
    serve((_) => _login('SUPER_ADMIN'));
    final identity = await repository.signIn(username: 'owner', pin: '123456');
    expect(identity.role, 'super_admin');
    expect(identity.userId, 'staff-1');
    expect(identity.username, 'owner');
    expect(identity.isAllowed, isTrue);
    expect(tokens.value?.accessToken, 'access-1');
    // The session's authorities are read after sign-in (points store sections).
    expect(server.calls, ['POST /api/v1/auth/login', 'GET /api/v1/session']);
    expect(server.bodies.first, {'username': 'owner', 'password': '123456'});
  });

  test('a sign-in replaces an old Supabase session left on the device', () async {
    await legacy.write(
      const AdminSession(
        accessToken: 'old',
        refreshToken: 'old-refresh',
        expiresAt: 4102444800,
        tokenType: 'bearer',
      ),
    );
    serve((_) => _login('ADMIN'));
    await repository.signIn(username: 'staff', pin: '123456');
    expect(await legacy.read(), isNull);
  });

  test('a member account is refused and its session ended', () async {
    serve(
      (options) => options.path.endsWith('/logout')
          ? ResponseBody.fromString('', 204)
          : _login('MEMBER'),
    );
    await expectLater(
      repository.signIn(username: '0991234567', pin: '123456'),
      throwsA(
        isA<AdminSignInFailure>().having(
          (f) => f.reason,
          'reason',
          AdminSignInFailureReason.notStaff,
        ),
      ),
    );
    expect(tokens.value, isNull);
    expect(server.calls, ['POST /api/v1/auth/login', 'POST /api/v1/auth/logout']);
  });

  test('wrong details and a locked account are told apart', () async {
    serve((_) => _json(401, {'code': 'INVALID_CREDENTIALS'}));
    await expectLater(
      repository.signIn(username: 'owner', pin: '000000'),
      throwsA(
        isA<AdminSignInFailure>().having(
          (f) => f.reason,
          'reason',
          AdminSignInFailureReason.invalidCredentials,
        ),
      ),
    );
    serve((_) => _json(423, {'code': 'ACCOUNT_LOCKED'}));
    await expectLater(
      repository.signIn(username: 'owner', pin: '000000'),
      throwsA(
        isA<AdminSignInFailure>().having(
          (f) => f.reason,
          'reason',
          AdminSignInFailureReason.locked,
        ),
      ),
    );
  });

  test('restore reads the role from the server session', () async {
    tokens.value = const AuthTokens(accessToken: 'a', refreshToken: 'r');
    serve(
      (_) => _json(200, {
        'subject': 'staff-1',
        'authorities': ['partner.tier.manage', 'ROLE_ADMIN'],
      }),
    );
    final identity = await repository.restore();
    expect(identity?.role, 'admin');
    expect(identity?.userId, 'staff-1');
    expect(identity?.authorities, {'partner.tier.manage', 'ROLE_ADMIN'});
    expect(server.calls, ['GET /api/v1/session']);
  });

  test('sign-in keeps the session authorities for the points store', () async {
    serve((options) {
      if (options.path.endsWith('/session')) {
        return _json(200, {
          'subject': 'staff-1',
          'authorities': ['ROLE_ADMIN', 'rewards.handover'],
        });
      }
      return _login('ADMIN');
    });
    final identity = await repository.signIn(username: 'staff', pin: '123456');
    expect(identity.authorities, {'ROLE_ADMIN', 'rewards.handover'});
  });

  test('sign-in still succeeds when the session cannot be read', () async {
    serve((options) {
      if (options.path.endsWith('/session')) {
        return _json(500, {'code': 'BOOM', 'message': 'x'});
      }
      return _login('ADMIN');
    });
    final identity = await repository.signIn(username: 'staff', pin: '123456');
    expect(identity.role, 'admin');
    expect(identity.authorities, isNull);
    expect(tokens.value?.accessToken, 'access-1');
  });

  test('restore without tokens asks nothing and signs nobody in', () async {
    serve((_) => _json(500, {}));
    expect(await repository.restore(), isNull);
    expect(server.calls, isEmpty);
  });

  test('restore of a session that is not staff signs out', () async {
    tokens.value = const AuthTokens(accessToken: 'a', refreshToken: 'r');
    serve(
      (options) => options.path.endsWith('/logout')
          ? ResponseBody.fromString('', 204)
          : _json(200, {
              'subject': 'member-1',
              'authorities': ['ROLE_MEMBER'],
            }),
    );
    expect(await repository.restore(), isNull);
    expect(tokens.value, isNull);
  });

  test('restore keeps the tokens when the network fails', () async {
    tokens.value = const AuthTokens(accessToken: 'a', refreshToken: 'r');
    serve((_) => throw DioException.connectionError(
      requestOptions: RequestOptions(path: '/api/v1/session'),
      reason: 'offline',
    ));
    await expectLater(repository.restore(), throwsA(isA<ApiFailure>()));
    expect(tokens.value, isNotNull);
  });

  group('restore through the shared refresh interceptor', () {
    late List<String> calls;
    late bool expired;

    ApiAdminAuthRepository real(int refreshStatus) {
      calls = [];
      expired = false;
      final dio = createJovxDio(
        baseUrl: 'http://test',
        tokens: tokens,
        onSessionExpired: () => expired = true,
      )..httpClientAdapter = _Server((options) {
          calls.add('${options.method} ${options.path}');
          return options.path.endsWith('/auth/refresh')
              ? _json(refreshStatus, {'code': 'X'})
              : _json(401, {'code': 'INVALID_TOKEN'});
        });
      return ApiAdminAuthRepository(api: JovxApi(dio), tokens: tokens, legacy: legacy);
    }

    test('a refresh that cannot complete keeps the session and asks for a retry', () async {
      tokens.value = const AuthTokens(accessToken: 'old', refreshToken: 'r');
      for (final status in [500, 503, 429]) {
        await expectLater(real(status).restore(), throwsA(isA<ApiFailure>()), reason: '$status');
        expect(tokens.value?.refreshToken, 'r', reason: '$status');
        expect(expired, isFalse);
        expect(calls, contains('POST /api/v1/auth/refresh'));
      }
    });

    test('a refused refresh token ends the session', () async {
      tokens.value = const AuthTokens(accessToken: 'old', refreshToken: 'r');
      expect(await real(401).restore(), isNull);
      expect(tokens.value, isNull);
    });
  });

  test('sign out ends the server session and forgets the tokens', () async {
    tokens.value = const AuthTokens(accessToken: 'a', refreshToken: 'r');
    serve((_) => ResponseBody.fromString('', 204));
    await repository.signOut();
    expect(tokens.value, isNull);
    expect(server.calls, ['POST /api/v1/auth/logout']);
    expect(server.bodies.single, {'refresh_token': 'r'});
  });
}
