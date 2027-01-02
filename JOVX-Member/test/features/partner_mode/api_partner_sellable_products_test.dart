import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/config/api_config.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_sales_repository.dart';

class _Server implements HttpClientAdapter {
  _Server(this.body);
  final Object body;
  String? path;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? request, Future<void>? cancel) async {
    path = options.uri.path;
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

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

void main() {
  test('a store\'s products carry a picture address the phone can open', () async {
    Map<String, Object?> product(String id, String? picture) => {
      'id': id,
      'name': ' قهوة ',
      'priceAmount': 1000,
      'memberPrice': 900,
      'currency': 'SYP',
      'points': 20,
      'stock': 3,
      'outOfStock': false,
      'coverImageUrl': picture,
    };
    final server = _Server([
      product('full', 'https://cdn.test/a.jpg'),
      product('path', '/api/v1/public/images/b.jpg'),
      product('none', null),
      product('blank', ' '),
    ]);
    final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())..httpClientAdapter = server;

    final products = await ApiPartnerSalesRepository(api: spring.JovxApi(dio)).products('s1');

    expect(server.path, '/api/v1/partner/sales/stores/s1/products');
    expect([for (final p in products) p.imageUrl], [
      'https://cdn.test/a.jpg',
      '${ApiConfig.baseUrl}/api/v1/public/images/b.jpg',
      null,
      null,
    ]);
    expect(products.first.name, 'قهوة');
    expect(products.first.memberPrice, 900);
  });
}
