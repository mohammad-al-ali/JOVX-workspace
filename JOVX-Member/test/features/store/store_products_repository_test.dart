import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart'
    show PartnerTier;
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';

class _Server implements HttpClientAdapter {
  _Server(this.body, {this.status});
  final Object Function(RequestOptions) body;

  /// The status each request is answered with; 200 when null.
  final int Function(RequestOptions)? status;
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
      status?.call(options) ?? 200,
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
  bool signedIn = false,
  int Function(RequestOptions)? status,
}) {
  final server = _Server(body, status: status);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
    ..httpClientAdapter = server;
  return (
    StoreProductsRepository(
      api: spring.JovxApi(dio),
      storeId: storeId,
      signedIn: signedIn ? () => true : null,
    ),
    server,
  );
}

Object _page(RequestOptions _) => {
  'total': 45,
  'offset': 0,
  'limit': 20,
  'items': [_item('a')],
};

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
  group('the random listing', () {
    test(
      'the opening state with a seed asks sort=RANDOM and the seed',
      () async {
        final (repository, server) = _api(_page);

        await repository.products(const StoreQuery(), seed: 123456);
        await repository.products(const StoreQuery(), offset: 20, seed: 123456);

        for (final (i, offset) in [(0, 0), (1, 20)]) {
          final sent = server.requests[i].queryParameters;
          expect(server.requests[i].path, '/api/v1/public/products');
          expect(sent['sort'], 'RANDOM');
          expect(sent['seed'], 123456, reason: 'the same seed on every page');
          expect(sent['offset'], offset);
          expect(sent['limit'], 20);
          expect(sent['q'], isNull);
          expect(sent['categoryId'], isNull);
        }
      },
    );

    test('a signed-in member asks the same from the member route', () async {
      final (repository, server) = _api(_page, signedIn: true);

      await repository.products(const StoreQuery(), seed: 7);

      expect(server.requests.single.path, '/api/v1/member/products');
      expect(server.requests.single.queryParameters['sort'], 'RANDOM');
      expect(server.requests.single.queryParameters['seed'], 7);
      expect(server.requests.single.queryParameters['favouritesOnly'], isNull);
    });

    test(
      'without a seed the opening state asks RECOMMENDED, no seed',
      () async {
        final (repository, server) = _api(_page);

        await repository.products(const StoreQuery());

        expect(server.requests.single.queryParameters['sort'], 'RECOMMENDED');
        expect(
          server.requests.single.queryParameters.containsKey('seed'),
          false,
        );
      },
    );

    final narrowed = <String, (StoreQuery, String)>{
      'a search text': (const StoreQuery(text: 'قهوة'), 'RECOMMENDED'),
      'a category': (const StoreQuery(categoryId: 'c1'), 'RECOMMENDED'),
      'favourites only': (const StoreQuery(favoritesOnly: true), 'RECOMMENDED'),
      'the stock filter': (const StoreQuery(inStockOnly: true), 'RECOMMENDED'),
      'a chosen order (discount)': (
        const StoreQuery(order: StoreOrder.biggestDiscount),
        'DISCOUNT_PERCENT_DESC',
      ),
      'a chosen order (price)': (
        const StoreQuery(order: StoreOrder.lowestPrice),
        'PRICE_ASC',
      ),
      'a chosen order (name)': (
        const StoreQuery(order: StoreOrder.name),
        'NAME',
      ),
    };
    for (final entry in narrowed.entries) {
      test(
        '${entry.key} keeps today\'s request even when a seed is given',
        () async {
          for (final signedIn in [false, true]) {
            final (repository, server) = _api(_page, signedIn: signedIn);

            await repository.products(entry.value.$1, seed: 99);

            final sent = server.requests.single.queryParameters;
            expect(sent['sort'], entry.value.$2);
            expect(sent.containsKey('seed'), false, reason: 'no seed sent');
          }
        },
      );
    }

    test('a 400 to the random request says the server does not know it, '
        'public and member alike', () async {
      for (final signedIn in [false, true]) {
        final (repository, server) = _api(
          (_) => {'code': 'INVALID_QUERY', 'message': 'sort'},
          signedIn: signedIn,
          status: (_) => 400,
        );

        await expectLater(
          repository.products(const StoreQuery(), seed: 5),
          throwsA(isA<StoreRandomUnsupported>()),
        );
        expect(
          server.requests.last.queryParameters['sort'],
          'RANDOM',
          reason: 'the last request was the random one',
        );
      }
    });

    test('other failures are not that: a 400 to another request, a 500 or '
        'a 401 to the random one', () async {
      final (plain, _) = _api((_) => {}, status: (_) => 400);
      await expectLater(
        plain.products(const StoreQuery(text: 'قهوة'), seed: 5),
        throwsA(isNot(isA<StoreRandomUnsupported>())),
      );
      await expectLater(
        plain.products(const StoreQuery()),
        throwsA(isNot(isA<StoreRandomUnsupported>())),
      );
      for (final status in [500, 503, 404, 401]) {
        final (repository, _) = _api((_) => {}, status: (_) => status);
        await expectLater(
          repository.products(const StoreQuery(), seed: 5),
          throwsA(isNot(isA<StoreRandomUnsupported>())),
        );
      }
    });
  });
  group('a category in sections', () {
    Map<String, Object?> section(
      String partner, {
      String tier = 'REGULAR',
      int count = 2,
      List<Object?>? products,
    }) => {
      'partnerId': partner,
      'partnerName': ' شريك $partner ',
      'tier': tier,
      'storeIds': ['s-$partner-1', 's-$partner-2'],
      'productCount': count,
      'products': products ?? [_item('$partner-1'), _item('$partner-2')],
    };

    Object sections(RequestOptions _) => {
      'total': 25,
      'offset': 0,
      'limit': 10,
      'nextOffset': 2,
      'sections': [section('g', tier: 'GOLD', count: 14), section('r')],
    };

    test('a guest asks the public route: the category, the offset, ten at '
        'a time', () async {
      final (repository, server) = _api(sections);

      final page = await repository.sections('c1', offset: 10);

      final request = server.requests.single;
      expect(request.path, '/api/v1/public/products/by-partner');
      expect(request.queryParameters['categoryId'], 'c1');
      expect(request.queryParameters['offset'], 10);
      expect(request.queryParameters['limit'], 10);
      expect(request.queryParameters.containsKey('sort'), isFalse);
      expect(page.total, 25);
      expect(page.nextOffset, 2, reason: 'what the server said, in sections');
      expect(page.sections.length, 2);
    });

    test('a signed-in member asks the member route', () async {
      final (repository, server) = _api(sections, signedIn: true);

      await repository.sections('c1');

      expect(server.requests.single.path, '/api/v1/member/products/by-partner');
      expect(server.requests.single.queryParameters['categoryId'], 'c1');
      expect(server.requests.single.queryParameters['offset'], 0);
    });

    test('a section carries the partner, its tier and stores, and the '
        'count of all its products', () async {
      final (repository, _) = _api(sections);

      final page = await repository.sections('c1');

      final gold = page.sections.first;
      expect(gold.partnerId, 'g');
      expect(gold.partnerName, 'شريك g');
      expect(gold.tier, PartnerTier.gold);
      expect(gold.storeIds, ['s-g-1', 's-g-2']);
      expect(gold.productCount, 14);
      expect([for (final p in gold.products) p.id], ['g-1', 'g-2']);
      expect(gold.products.first.memberPrice, 900);
      expect(gold.hasMore, isTrue);
      final regular = page.sections.last;
      expect(regular.tier, isNull, reason: 'a regular partner has no tier');
      expect(regular.hasMore, isFalse);
    });

    test('the member route says which products are favourites', () async {
      final (repository, _) = _api(
        (_) => {
          'total': 1,
          'offset': 0,
          'limit': 10,
          'sections': [
            section(
              'g',
              products: [
                {..._item('g-1'), 'favourite': true},
                _item('g-2'),
              ],
            ),
          ],
        },
        signedIn: true,
      );

      final page = await repository.sections('c1');

      expect(
        [for (final p in page.sections.single.products) p.favorite],
        [true, false],
      );
      expect(page.nextOffset, isNull, reason: 'the last page');
    });

    test('a product a card cannot show is left out, and a section with '
        'none is too', () async {
      final (repository, _) = _api(
        (_) => {
          'total': 2,
          'offset': 0,
          'limit': 10,
          'nextOffset': 2,
          'sections': [
            section(
              'g',
              products: [
                {'id': 'broken'},
                _item('g-2'),
              ],
            ),
            section(
              'x',
              products: [
                {'id': 'broken'},
              ],
            ),
          ],
        },
      );

      final page = await repository.sections('c1');

      expect([for (final s in page.sections) s.partnerId], ['g']);
      expect([for (final p in page.sections.single.products) p.id], ['g-2']);
    });

    test("a page whose sections cannot be shown does not end the list: the "
        "server's next offset is followed", () async {
      final (repository, _) = _api(
        (_) => {
          'total': 12,
          'offset': 0,
          'limit': 10,
          'nextOffset': 10,
          'sections': [
            section(
              'x',
              products: [
                {'id': 'broken'},
              ],
            ),
          ],
        },
      );

      final page = await repository.sections('c1');

      expect(page.sections, isEmpty);
      expect(page.nextOffset, 10);
    });

    test('the last page, with a section or not, says no next page', () async {
      final (repository, _) = _api(
        (_) => {
          'total': 12,
          'offset': 10,
          'limit': 10,
          'sections': [
            section(
              'x',
              products: [
                {'id': 'broken'},
              ],
            ),
          ],
        },
      );

      expect((await repository.sections('c1', offset: 10)).nextOffset, isNull);
    });

    test(
      'an empty page ends the list, whatever next offset it names',
      () async {
        final (repository, _) = _api(
          (_) => {
            'total': 0,
            'offset': 0,
            'limit': 10,
            'nextOffset': 10,
            'sections': <Object>[],
          },
        );

        final page = await repository.sections('c1');

        expect(page.sections, isEmpty);
        expect(page.nextOffset, isNull);
      },
    );

    test('a 404 says the server has no such route, public and member '
        'alike', () async {
      for (final signedIn in [false, true]) {
        final (repository, server) = _api(
          (_) => {'code': 'NOT_FOUND'},
          signedIn: signedIn,
          status: (_) => 404,
        );

        await expectLater(
          repository.sections('c1'),
          throwsA(isA<StoreSectionsUnsupported>()),
        );
        expect(
          server.requests.last.path,
          '/api/v1/public/products/by-partner',
          reason: 'the member route is tried first, then the public one',
        );
      }
    });

    test('other failures are not that: a 500, a 400, no connection', () async {
      for (final status in [500, 503, 400, 401]) {
        final (repository, _) = _api((_) => {}, status: (_) => status);
        await expectLater(
          repository.sections('c1'),
          throwsA(isNot(isA<StoreSectionsUnsupported>())),
        );
      }
    });

    test('a member route that fails falls back to the public one, without '
        'hearts', () async {
      final (repository, server) = _api(
        sections,
        signedIn: true,
        status: (request) => request.path.contains('/member/') ? 500 : 200,
      );

      final page = await repository.sections('c1');

      expect(
        [for (final r in server.requests) r.path],
        [
          '/api/v1/member/products/by-partner',
          '/api/v1/public/products/by-partner',
        ],
      );
      expect(page.sections.length, 2);
    });
  });
}
