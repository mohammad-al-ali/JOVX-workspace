import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/features/get_card/data/spring_card_contact_repository.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body);
  final String body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(body, 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

Future<(String?, _Adapter)> _read(Object? phone) async {
  final adapter = _Adapter(jsonEncode({'whatsappPhone': phone}));
  final dio = Dio(BaseOptions(baseUrl: 'https://api.jovx.test'))
    ..httpClientAdapter = adapter;
  final result = await SpringCardContactRepository(
    api: spring.JovxApi(dio),
  ).whatsappPhone();
  return (result, adapter);
}

void main() {
  test('reads the public card contact without a session', () async {
    final (phone, adapter) = await _read(' +963944123456 ');
    expect(phone, '+963944123456');
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/api/v1/public/card-contact');
    expect(request.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
  });

  test('no number set is null', () async {
    expect((await _read(null)).$1, isNull);
    expect((await _read('  ')).$1, isNull);
  });
}
