import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_contact_phone_repository.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async {
    requests.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async =>
      throw DioException.connectionError(requestOptions: options, reason: 'offline');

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

ApiPartnerContactPhoneRepository _repository(HttpClientAdapter adapter) {
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = adapter;
  return ApiPartnerContactPhoneRepository(api: spring.JovxApi(dio));
}

Map<String, Object?> _body(RequestOptions request) {
  final data = request.data;
  return Map<String, Object?>.from(data is String ? jsonDecode(data) as Map : data as Map);
}

Matcher _fails(String code, {int? status}) => throwsA(
      isA<JovxApiException>()
          .having((error) => error.code, 'code', code)
          .having((error) => error.status, 'status', status),
    );

void main() {
  test('reads the stored number from the partner route', () async {
    final server = _Server((_) => (200, {'partnerContactPhone': '+963944123456'}));

    final phone = await _repository(server).load();

    expect(server.requests.single.method, 'GET');
    expect(server.requests.single.path, '/api/v1/partner/contact-phone');
    expect(phone, '+963944123456');
  });

  test('a partner without a number reads null, whether the key is null or missing', () async {
    expect(await _repository(_Server((_) => (200, {'partnerContactPhone': null}))).load(), isNull);
    expect(await _repository(_Server((_) => (200, <String, Object?>{}))).load(), isNull);
  });

  test('saves the number trimmed and nothing else, and returns what the server stored', () async {
    final server = _Server((_) => (200, {'partnerContactPhone': '+963944123456'}));

    final stored = await _repository(server).save('  0944123456 ');

    final request = server.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/api/v1/partner/contact-phone');
    expect(_body(request), {'partnerContactPhone': '0944123456'});
    expect(stored, '+963944123456');
  });

  test('blank and null clear the number (nothing is sent for it)', () async {
    final server = _Server((_) => (200, {'partnerContactPhone': null}));
    final repository = _repository(server);

    expect(await repository.save('   '), isNull);
    expect(await repository.save(null), isNull);

    expect(server.requests.map(_body).toList(), [<String, Object?>{}, <String, Object?>{}]);
  });

  test('does not validate or rewrite a number: the server decides', () async {
    final server = _Server((_) => (400, {'code': 'INVALID_PHONE_NUMBER', 'message': 'x'}));

    await expectLater(_repository(server).save('abc'), _fails('INVALID_PHONE_NUMBER', status: 400));
    expect(_body(server.requests.single), {'partnerContactPhone': 'abc'});
  });

  test('401 is AUTH_REQUIRED', () async {
    final repository = _repository(_Server((_) => (401, {'code': 'UNAUTHENTICATED', 'message': 'x'})));

    await expectLater(repository.load(), _fails('AUTH_REQUIRED', status: 401));
  });

  test('an employee gets 403 on read and on save', () async {
    final repository = _repository(_Server((_) => (403, {'code': 'FORBIDDEN', 'message': 'x'})));

    await expectLater(repository.load(), _fails('FORBIDDEN', status: 403));
    await expectLater(repository.save('0944123456'), _fails('FORBIDDEN', status: 403));
  });

  test('no connection is NETWORK_ERROR', () async {
    final repository = _repository(_Offline());

    await expectLater(repository.load(), _fails('NETWORK_ERROR'));
    await expectLater(repository.save('0944123456'), _fails('NETWORK_ERROR'));
  });
}
