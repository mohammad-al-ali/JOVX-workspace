import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/account/data/account_repository.dart';

class _Sessions extends SessionStore {
  @override
  Future<StoredSession?> readMember() async => StoredSession(accessToken: 'a', refreshToken: 'r');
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

Map<String, Object?> _request(String status) => {
      'id': 'd1',
      'requestRef': 'DEL-1',
      'status': status,
      'source': 'APP',
      'requestedAt': '2026-11-20T10:00:00Z',
      'updatedAt': '2026-11-20T10:00:00Z',
      'completedAt': null,
      'errorCode': null,
    };

void main() {
  AccountRepository repository(_Server server) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    return AccountRepository(sessions: _Sessions(), memberApi: spring.JovxApi(dio));
  }

  test('the status keeps the words the screen shows', () async {
    final pending = await repository(_Server((_) => _json(200, {'request': _request('PENDING')}))).deletionStatus();
    expect(pending!.isPending, isTrue);
    expect(pending.requestRef, 'DEL-1');
  });

  test('no request and a cancelled request both show the form', () async {
    expect(await repository(_Server((_) => _json(200, {'request': null}))).deletionStatus(), isNull);
    expect(
      await repository(_Server((_) => _json(200, {'request': _request('CANCELLED')}))).deletionStatus(),
      isNull,
    );
  });

  test('a request is sent with the current PIN and cancelled through the API', () async {
    final server = _Server((_) => _json(200, _request('PENDING')));
    final account = repository(server);

    await account.requestDeletion(currentPin: 'pin');
    await account.cancelDeletion();

    expect(server.calls.map((c) => '${c.method} ${c.path}'), [
      'POST /api/v1/member/account-deletion',
      'POST /api/v1/member/account-deletion/cancellation',
    ]);
    expect((jsonDecode(jsonEncode(server.calls.first.data)) as Map)['currentPin'], 'pin');
  });

  test('the birth date is saved as a calendar day', () async {
    final server = _Server((_) => ResponseBody.fromString('', 204));

    await repository(server).updateBirthDate(DateTime(1995, 3, 2));

    expect('${server.calls.single.method} ${server.calls.single.path}', 'PUT /api/v1/member/birth-date');
    expect((jsonDecode(jsonEncode(server.calls.single.data)) as Map)['birthDate'], '1995-03-02');
  });

  test('a wrong PIN surfaces the server code and its message', () async {
    final server = _Server((_) => _json(400, {'code': 'CURRENT_PIN_INCORRECT', 'status': 400}));

    try {
      await repository(server).requestDeletion(currentPin: 'pin');
      fail('expected a failure');
    } on JovxApiException catch (error) {
      expect(error.code, 'CURRENT_PIN_INCORRECT');
      expect(accountErrorText(error), 'الرمز السري الحالي غير صحيح.');
    }
  });
}
