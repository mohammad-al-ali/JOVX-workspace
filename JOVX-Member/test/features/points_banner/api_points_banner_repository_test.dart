import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/features/points_banner/data/api_points_banner_repository.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body);
  final String body;
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    body,
    200,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

ApiPointsBannerRepository repo(String body) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = _Adapter(body);
  return ApiPointsBannerRepository(
    api: spring.JovxApi(dio),
    baseUrl: 'https://api.test',
  );
}

void main() {
  test('visible=false is no banner', () async {
    expect(await repo('{"visible":false}').load(), isNull);
  });

  test('the image path is resolved against the API base', () async {
    final b = await repo(
      '{"visible":true,"title":"T","text":" ","imageUrl":"/api/v1/public/images/ads/a/x.jpg"}',
    ).load();
    expect(b?.title, 'T');
    expect(b?.text, isNull);
    expect(b?.imageUrl, 'https://api.test/api/v1/public/images/ads/a/x.jpg');
  });
}
