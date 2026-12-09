import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/network/jovx_api.dart'
    show JovxApiException;
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';

/// Answers each request with a status and a JSON body; null is "no network".
class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object?)? Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    final reply = answer(options);
    if (reply == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final (status, body) = reply;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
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

Map<String, Object?> _item(String id, {bool? favourite}) => {
  'id': id,
  'name': 'منتج $id',
  'storeName': 'متجر',
  'priceAmount': 1000,
  'memberPriceAmount': 900,
  'discountPercent': 10,
  'points': 80,
  'outOfStock': false,
  'imageUrls': <String>[],
  'favourite': ?favourite,
};

Map<String, Object?> _page(List<Map<String, Object?>> items) => {
  'total': items.length,
  'offset': 0,
  'limit': 20,
  'items': items,
};

(StoreProductsRepository, _Server) _api(
  (int, Object?)? Function(RequestOptions) answer, {
  bool Function()? signedIn,
  String? storeId,
}) {
  final server = _Server(answer);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
    ..httpClientAdapter = server;
  return (
    StoreProductsRepository(
      api: spring.JovxApi(dio),
      signedIn: signedIn,
      storeId: storeId,
    ),
    server,
  );
}

void main() {
  const member = '/api/v1/member/products';
  const public = '/api/v1/public/products';

  test(
    'a signed-in member reads the same list with its favourites told',
    () async {
      final (repository, server) = _api(
        (_) => (
          200,
          _page([
            _item('a', favourite: true),
            _item('b', favourite: false),
            _item('c'),
          ]),
        ),
        signedIn: () => true,
        storeId: 's1',
      );

      final page = await repository.products(
        const StoreQuery(text: 'قهوة', categoryId: 'c1', inStockOnly: true),
        offset: 20,
      );

      final request = server.requests.single;
      expect(request.path, member);
      final sent = request.queryParameters;
      expect(sent['q'], 'قهوة');
      expect(sent['categoryId'], 'c1');
      expect(sent['storeId'], 's1');
      expect(sent['inStock'], true);
      expect(sent['sort'], 'RECOMMENDED');
      expect(sent['offset'], 20);
      expect(sent['limit'], 20);
      expect(sent['favouritesOnly'], isNull);
      expect(
        [for (final p in page.offers) p.favorite],
        [true, false, false],
        reason: 'a product without the flag is not a favourite',
      );
    },
  );

  test('a guest reads the public list, where nothing is a favourite', () async {
    var signedIn = false;
    final (repository, server) = _api(
      (_) => (200, _page([_item('a')])),
      signedIn: () => signedIn,
    );

    final page = await repository.products(const StoreQuery());
    expect(server.requests.single.path, public);
    expect(page.offers.single.favorite, isFalse);

    // Asked each time: the same repository follows a sign-in.
    signedIn = true;
    await repository.products(const StoreQuery());
    expect(server.requests.last.path, member);
  });

  test('the favourites list asks the member route for the favourites only, '
      'in every order', () async {
    final (repository, server) = _api(
      (_) => (200, _page([_item('a', favourite: true)])),
    );

    final page = await repository.products(
      const StoreQuery(favoritesOnly: true),
    );
    await repository.products(
      const StoreQuery(favoritesOnly: true, order: StoreOrder.lowestPrice),
    );
    await repository.products(
      const StoreQuery(favoritesOnly: true, order: StoreOrder.biggestDiscount),
    );
    await repository.products(
      const StoreQuery(favoritesOnly: true, order: StoreOrder.name),
    );

    expect(page.offers.single.favorite, isTrue);
    expect([for (final r in server.requests) r.path], List.filled(4, member));
    expect(
      [for (final r in server.requests) r.queryParameters['favouritesOnly']],
      List.filled(4, true),
    );
    expect(
      [for (final r in server.requests) r.queryParameters['sort']],
      ['RECOMMENDED', 'PRICE_ASC', 'DISCOUNT_PERCENT_DESC', 'NAME'],
    );
  });

  test('a server that refuses the member list still opens the Store, '
      'without the hearts', () async {
    for (final status in [403, 404, 500]) {
      final (repository, server) = _api(
        (request) => request.path == member
            ? (status, {'code': 'HTTP_$status'})
            : (200, _page([_item('a')])),
        signedIn: () => true,
      );

      final page = await repository.products(const StoreQuery());

      expect([for (final r in server.requests) r.path], [member, public]);
      expect(page.offers.single.id, 'a');
      expect(page.offers.single.favorite, isFalse);
    }
  });

  test('the favourites themselves have no public list to fall back on, '
      'and no network is no list', () async {
    final (refused, refusedServer) = _api(
      (_) => (404, {'code': 'NOT_FOUND'}),
      signedIn: () => true,
    );
    await expectLater(
      refused.products(const StoreQuery(favoritesOnly: true)),
      throwsA(isA<JovxApiException>()),
    );
    expect(refusedServer.requests.single.path, member);

    final (offline, offlineServer) = _api((_) => null, signedIn: () => true);
    await expectLater(
      offline.products(const StoreQuery()),
      throwsA(
        isA<JovxApiException>().having((e) => e.code, 'code', 'NETWORK_ERROR'),
      ),
    );
    expect(
      [for (final r in offlineServer.requests) r.path],
      [member],
      reason: 'the public list would not arrive either',
    );
  });

  test('a heart is marked with PUT and removed with DELETE', () async {
    final (repository, server) = _api((_) => (204, null));

    await repository.setFavorite('p1', favorite: true);
    await repository.setFavorite('p1', favorite: false);

    expect(
      [for (final r in server.requests) (r.method, r.path)],
      [
        ('PUT', '/api/v1/member/products/p1/favourite'),
        ('DELETE', '/api/v1/member/products/p1/favourite'),
      ],
    );
  });

  test('a product that cannot be a favourite says why', () async {
    final (repository, _) = _api(
      (_) => (404, {'code': 'PRODUCT_NOT_FOUND', 'message': 'x'}),
    );

    await expectLater(
      repository.setFavorite('gone', favorite: true),
      throwsA(
        isA<JovxApiException>()
            .having((e) => e.code, 'code', 'PRODUCT_NOT_FOUND')
            .having((e) => e.status, 'status', 404),
      ),
    );
  });
}
