import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/auth/data/auth_repository.dart';

class _Sessions extends SessionStore {
  StoredSession? stored = StoredSession(accessToken: 'a', refreshToken: 'r');

  @override
  Future<StoredSession?> readMember() async => stored;
}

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

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

void main() {
  late _Sessions sessions;
  setUp(() => sessions = _Sessions());

  AuthRepository repository(_Server server) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    return AuthRepository(sessions: sessions, memberApi: spring.JovxApi(dio));
  }

  Map<String, Object?> sent(RequestOptions options) =>
      jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;

  test('a PIN reset works signed out and returns the new recovery code', () async {
    sessions.stored = null;
    final server = _Server((_) => _json(200, {'recoveryCode': 'RC-AAAA-BBBB-CCCC'}));

    final result = await repository(server).resetPin(identifier: 'JVX-000001', recoveryCode: 'old', newPin: 'new');

    expect(result.recoveryCode, 'RC-AAAA-BBBB-CCCC');
    expect(server.calls.single.path, '/api/v1/auth/pin-reset');
    expect(sent(server.calls.single), {'username': 'JVX-000001', 'recoveryCode': 'old', 'newPin': 'new'});
  });

  test('rotation needs a session and sends the current PIN', () async {
    final server = _Server((_) => _json(200, {'recoveryCode': 'RC-DDDD-EEEE-FFFF'}));

    await repository(server).rotateRecoveryCode(currentPin: 'pin');
    expect(server.calls.single.path, '/api/v1/member/recovery-code/rotation');
    expect(sent(server.calls.single), {'currentPin': 'pin'});

    sessions.stored = null;
    await expectLater(
      repository(server).rotateRecoveryCode(currentPin: 'pin'),
      throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'AUTH_REQUIRED')),
    );
    expect(server.calls, hasLength(1));
  });

  test('a wrong recovery code surfaces the server code', () async {
    final server = _Server((_) => _json(400, {'code': 'INVALID_RECOVERY', 'status': 400}));

    await expectLater(
      repository(server).resetPin(identifier: 'x', recoveryCode: 'y', newPin: 'z'),
      throwsA(isA<JovxApiException>().having((e) => e.code, 'code', 'INVALID_RECOVERY')),
    );
  });
}
