import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';

class _Server implements HttpClientAdapter {
  _Server(this.body);
  final Object Function(RequestOptions) body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body(options)),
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

Map<String, Object?> _item(String id, {bool outOfStock = false}) => {
  'id': id,
  'name': 'منتج $id',
  'description': ' وصف ',
  'storeName': 'متجر',
  'categoryId': 'c1',
  'categoryName': 'وجبات',
  'priceAmount': 1000,
  'memberPriceAmount': 900,
  'discountPercent': 10,
  'points': 80,
  'outOfStock': outOfStock,
  'imageUrls': <String>[],
};

(StoreProductsRepository, _Server) _api(
  Object Function(RequestOptions) body, {
  String? storeId,
}) {
  final server = _Server(body);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
    ..httpClientAdapter = server;
  return (
    StoreProductsRepository(api: spring.JovxApi(dio), storeId: storeId),
    server,
  );
}

void main() {
  test('a product keeps its store, its city and every picture', () async {
    final (repository, _) = _api(
      (_) => {
        'total': 3,
        'items': [
          {
            ..._item('a'),
            'storeId': ' s1 ',
            'cityName': ' حلب ',
            'imageUrls': ['https://cdn/1.png', ' ', '/api/v1/img/2.png'],
          },
          // Nothing of the three: the defaults are empty, not null.
          _item('b'),
        ],
      },
    );

    final page = await repository.products(const StoreQuery());

    final first = page.offers.first;
    expect(first.storeId, 's1');
    expect(first.cityName, 'حلب');
    expect(first.imageUrl, 'https://cdn/1.png');
    expect(first.imageUrls, hasLength(2), reason: 'a blank picture is dropped');
    expect(first.imageUrls.first, first.imageUrl);
    expect(first.imageUrls.last, endsWith('/api/v1/img/2.png'));
    expect(first.imageUrls.last, startsWith('http'));
    final second = page.offers.last;
    expect(second.storeId, isEmpty);
    expect(second.cityName, isEmpty);
    expect(second.imageUrl, isEmpty);
    expect(second.imageUrls, isEmpty);
  });

  test("a partner's page asks for the products of its store only", () async {
    final (repository, server) = _api(
      (_) => {
        'total': 1,
        'offset': 0,
        'limit': 20,
        'items': [_item('a')],
      },
      storeId: 's1',
    );

    final page = await repository.products(const StoreQuery());

    expect(server.requests.single.path, '/api/v1/public/products');
    expect(server.requests.single.queryParameters['storeId'], 's1');
    expect(page.total, 1);
    expect(page.nextOffset, isNull);
  });

  test(
    'the opening list asks the server for its recommended order, 20 at a time',
    () async {
      final (repository, server) = _api(
        (_) => {
          'total': 45,
          'offset': 0,
          'limit': 20,
          'items': [
            _item('a'),
            _item('b', outOfStock: true),
            {'id': 'broken'},
          ],
        },
      );

      final page = await repository.products(const StoreQuery());

      final request = server.requests.single;
      expect(request.path, '/api/v1/public/products');
      expect(request.queryParameters['sort'], 'RECOMMENDED');
      expect(request.queryParameters['limit'], 20);
      expect(request.queryParameters['offset'], 0);
      expect(request.queryParameters['q'], isNull);
      expect(request.queryParameters['categoryId'], isNull);
      expect(request.queryParameters['inStock'], isNull);
      expect(request.queryParameters['storeId'], isNull);
      expect(page.total, 45);
      expect(
        [for (final p in page.offers) p.id],
        ['a', 'b'],
        reason: 'an item a card cannot show is left out',
      );
      expect(page.offers.first.memberPrice, 900);
      expect(page.offers.first.points, 80);
      expect(page.offers.first.description, 'وصف');
      expect(page.offers.first.outOfStock, isFalse);
      expect(page.offers.last.outOfStock, isTrue);
      expect(
        page.nextOffset,
        3,
        reason: 'the next page starts after what the server sent',
      );
    },
  );

  test('search, category, stock and order are sent to the server', () async {
    final (repository, server) = _api(
      (_) => {
        'total': 21,
        'offset': 20,
        'limit': 20,
        'items': [_item('z')],
      },
    );

    final page = await repository.products(
      const StoreQuery(
        text: 'قهوة',
        categoryId: 'c1',
        inStockOnly: true,
        order: StoreOrder.lowestPrice,
      ),
      offset: 20,
    );

    final sent = server.requests.single.queryParameters;
    expect(sent['q'], 'قهوة');
    expect(sent['categoryId'], 'c1');
    expect(sent['inStock'], true);
    expect(sent['sort'], 'PRICE_ASC');
    expect(sent['offset'], 20);
    expect(page.nextOffset, isNull, reason: 'the last page');

    await repository.products(
      const StoreQuery(order: StoreOrder.biggestDiscount),
    );
    await repository.products(const StoreQuery(order: StoreOrder.name));
    expect(server.requests[1].queryParameters['sort'], 'DISCOUNT_PERCENT_DESC');
    expect(server.requests[2].queryParameters['sort'], 'NAME');
  });

  test(
    'an empty page ends the list and the categories keep the server order',
    () async {
      final (repository, server) = _api(
        (request) => request.path.endsWith('/product-categories')
            ? [
                {'id': 'c2', 'name': ' ملابس ', 'sortOrder': 1, 'active': true},
                {'id': 'c1', 'name': 'وجبات', 'sortOrder': 2, 'active': true},
                {'id': 'c3', 'name': ' '},
              ]
            : {'total': 0, 'offset': 0, 'limit': 20, 'items': <Object>[]},
      );

      expect(
        (await repository.products(const StoreQuery())).nextOffset,
        isNull,
      );
      final categories = await repository.categories();
      expect(
        [for (final c in categories) (c.id, c.name)],
        [('c2', 'ملابس'), ('c1', 'وجبات')],
      );
      expect(server.requests.last.path, '/api/v1/public/product-categories');
    },
  );
}
