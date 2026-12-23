import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart'
    show FlutterMap, TileCoordinates, TileLayer, TileProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_rating_badge.dart';
import 'package:jovx_flutter_clean/features/partners/data/partner_directory_repository.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart'
    show JovxApiException;
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_favourites_repository.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_directory_controller.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_tier_card_painter.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partners_screen.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/partners_map_sheet.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/partners_category_rail.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_error_state.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/jovx_partner_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request,
    Future<void>? cancel,
  ) async {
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

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

(SpringPartnerDirectoryRepository, _Server) _api(
  (int, Object) Function(RequestOptions) answer,
) {
  final server = _Server(answer);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
    ..httpClientAdapter = server;
  return (
    SpringPartnerDirectoryRepository(
      api: spring.JovxApi(dio),
      baseUrl: 'http://test',
    ),
    server,
  );
}

Map<String, Object?> _item(String id, {String? tier, int? distance}) => {
  'id': id,
  'name': 'متجر $id',
  'category': 'الطعام',
  'discountPercent': 10,
  'tier': ?tier,
  'latitude': 33.5,
  'longitude': 36.3,
  'distanceMeters': ?distance,
};

DirectoryStore _store(
  String id, {
  PartnerTier? tier,
  int? distance,
  String? partnerId,
  double? average,
  int ratings = 0,
  String category = 'الطعام',
  double discount = 10,
}) => DirectoryStore(
  id: id,
  name: 'متجر $id',
  category: category,
  discountPercent: discount,
  tier: tier,
  latitude: 33.5,
  longitude: 36.3,
  distanceMeters: distance,
  partnerId: partnerId,
  ratingAverage: average,
  ratingCount: ratings,
);

PartnerSummary _legacy(
  String id,
  String name, {
  List<String> branches = const [],
}) => PartnerSummary(
  id: id,
  slug: id,
  name: name,
  category: 'الطعام',
  discount: 5,
  imageUrl: 'https://example.test/$id.jpg',
  description: '',
  location: '',
  featured: false,
  branches: [
    for (final branch in branches)
      PartnerBranch(
        id: branch,
        name: name,
        city: '',
        address: '',
        latitude: null,
        longitude: null,
      ),
  ],
);

/// Map tiles that draw nothing and ask no network.
class _NoTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
        ),
      );
}

TileLayer _tiles() => TileLayer(
  urlTemplate: 'https://tiles.test/{z}/{x}/{y}.png',
  tileProvider: _NoTiles(),
);

/// One request the page made.
class _Call {
  _Call(
    this.filters,
    this.seed,
    this.offset,
    this.limit,
    this.latitude,
    this.longitude,
  );
  final DirectoryFilters filters;
  final int? seed;
  final int offset;
  final int limit;
  final double? latitude;
  final double? longitude;

  /// The small request that only reads how many featured stores there are.
  bool get isProbe =>
      limit == 1 && filters.tier == DirectoryTierFilter.featured;
}

/// Answers like the server, page by page: the flat list of [pages] in the
/// default order, narrowed by the filters (the category is matched by name
/// here), and, for the random listing, in an order that depends only on the
/// seed (the list turned by the seed, so seed 0 is the default order).
class _Directory implements PartnerDirectoryRepository {
  _Directory(
    this.pages, {
    this.unavailable = false,
    this.searches = const {},
    this.searchFails = false,
    this.categoryList = const [],
    this.favouritePartners = const {},
  });
  final List<DirectoryPage> pages;
  final bool unavailable;

  /// The server's answer to each search text; others find nothing.
  final Map<String, List<DirectoryStore>> searches;
  final bool searchFails;
  final List<StoreCategory> categoryList;

  /// The Spring partners the signed-in account marked: the server keeps only
  /// their stores when the favorites are asked for.
  final Set<String> favouritePartners;

  /// When set, a request waits for the completer of its search text.
  Map<String, Completer<void>>? holds;

  /// A request at this offset waits for its completer.
  final pageHolds = <int, Completer<void>>{};

  /// The next request at this offset fails once.
  final failOffsets = <int>{};

  /// Every request, in order.
  final calls = <_Call>[];

  /// The requests for the random listing, and for any other list (the small
  /// featured count is in neither).
  final asked = <(double?, double?, int)>[];
  final applied = <(DirectoryFilters, double?, double?)>[];

  /// The requests that read a page (not the small featured count).
  List<_Call> get pageCalls => [
    for (final call in calls)
      if (!call.isProbe) call,
  ];
  List<_Call> get probes => [
    for (final call in calls)
      if (call.isProbe) call,
  ];

  /// The search texts sent.
  List<String> get searched => [
    for (final (filters, _, _) in applied)
      if (filters.text.isNotEmpty) filters.text,
  ];

  List<DirectoryStore> get everyone => [
    for (final page in pages) ...page.items,
  ];

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async {
    final size = limit ?? 50;
    final call = _Call(filters, seed, offset, size, latitude, longitude);
    calls.add(call);
    if (!call.isProbe) {
      if (filters.isRandomListing) {
        asked.add((latitude, longitude, offset));
      } else {
        applied.add((filters, latitude, longitude));
      }
    }
    if (unavailable) throw const PartnerDirectoryUnavailable();
    // The holds are read now, so a test can set the next one at once.
    final textHold = holds?[filters.text];
    final pageHold = pageHolds[offset];
    await textHold?.future;
    if (!call.isProbe) {
      await pageHold?.future;
      if (failOffsets.remove(offset)) throw StateError('offline');
    }
    if (searchFails && !filters.isRandomListing) throw StateError('offline');
    var found = filters.text.isEmpty
        ? everyone
        : (searches[filters.text] ?? const <DirectoryStore>[]);
    found = [
      for (final store in found)
        if ((filters.categoryId == null ||
                store.category == filters.categoryId) &&
            (filters.tier == DirectoryTierFilter.any || store.tier != null) &&
            (!filters.favouritesOnly ||
                favouritePartners.contains(store.partnerId)))
          store,
    ];
    final located = latitude != null && longitude != null;
    switch (filters.sort) {
      case DirectorySort.nearest when located:
        found.sort(
          (a, b) => (a.distanceMeters ?? 1 << 30).compareTo(
            b.distanceMeters ?? 1 << 30,
          ),
        );
      case DirectorySort.discount:
        found.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
      default:
        if (filters.isRandomListing && seed != null && found.isNotEmpty) {
          final turn = seed % found.length;
          found = [...found.skip(turn), ...found.take(turn)];
        }
    }
    return DirectoryPage(
      found.skip(offset).take(size).toList(),
      total: found.length,
    );
  }

  int categoriesAsked = 0;

  @override
  Future<List<StoreCategory>> categories() async {
    categoriesAsked++;
    return categoryList;
  }

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async => null;
}

/// A server with no favourites, so a page test never reaches the network.
class _NoFavourites implements PartnerFavouritesRepository {
  @override
  Future<Set<String>> ids() async => const {};
  @override
  Future<void> set(String partnerId, {required bool favourite}) async {}
}

/// The server's hearts of one account, recording what the page asks.
class _Hearts implements PartnerFavouritesRepository {
  _Hearts(this.marked);
  final Set<String> marked;
  final sets = <(String, bool)>[];
  int reads = 0;
  Object? failWith;

  @override
  Future<Set<String>> ids() async {
    reads++;
    return {...marked};
  }

  @override
  Future<void> set(String partnerId, {required bool favourite}) async {
    sets.add((partnerId, favourite));
    final error = failWith;
    if (error != null) throw error;
    favourite ? marked.add(partnerId) : marked.remove(partnerId);
  }
}

class _GuestController extends JovxController {
  _GuestController([PartnerFavouritesRepository? favourites])
    : super(partnerFavouritesRepo: favourites ?? _NoFavourites());

  bool signedIn = false;

  @override
  bool get loggedIn => signedIn;

  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<void> refreshMember() async {}
}

/// A server whose order moved between two pages: the second page repeats the
/// last store of the first.
class _Shifting implements PartnerDirectoryRepository {
  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async => offset == 0
      ? DirectoryPage([_store('a'), _store('b')], total: 3)
      : DirectoryPage([_store('b'), _store('c')], total: 3);

  @override
  Future<List<StoreCategory>> categories() async => const [];

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async => null;
}

void main() {
  group('repository', () {
    test('reads the stores with the location and maps the tiers', () async {
      final (repository, server) = _api(
        (_) => (
          200,
          {
            'total': 2,
            'offset': 0,
            'limit': 50,
            'items': [
              _item('a', tier: 'GOLD', distance: 1200),
              _item('b', tier: 'REGULAR'),
            ],
          },
        ),
      );
      final page = await repository.stores(latitude: 33.5, longitude: 36.3);
      final query = server.requests.single.queryParameters;
      expect(server.requests.single.path, '/api/v1/public/stores');
      expect(query['lat'], 33.5);
      expect(query['lng'], 36.3);
      expect(query['limit'], 50);
      expect(page.total, 2);
      expect(page.items.map((s) => s.tier), [PartnerTier.gold, null]);
      expect(page.items.first.distanceKm, 1.2);
      expect(query.containsKey('q'), isFalse);
    });

    test('keeps the address details of a store, trimmed', () async {
      final (repository, _) = _api(
        (_) => (
          200,
          {
            'total': 2,
            'offset': 0,
            'limit': 50,
            'items': [
              {..._item('a'), 'addressDetails': ' بجانب الصيدلية '},
              _item('b'),
            ],
          },
        ),
      );
      final page = await repository.stores();
      expect(page.items.first.addressDetails, 'بجانب الصيدلية');
      expect(page.items.last.addressDetails, isEmpty);
    });

    test('keeps the WhatsApp phone of a store, trimmed, empty when absent', () async {
      final (repository, _) = _api(
        (_) => (
          200,
          {
            'total': 2,
            'offset': 0,
            'limit': 50,
            'items': [
              {..._item('a'), 'whatsappPhone': ' +963944123456 '},
              _item('b'),
            ],
          },
        ),
      );
      final page = await repository.stores();
      expect(page.items.first.whatsappPhone, '+963944123456');
      expect(page.items.last.whatsappPhone, isEmpty);
    });

    group('one store', () {
      test('reads the store from its own route, with its WhatsApp phone', () async {
        final (repository, server) = _api(
          (_) => (
            200,
            {
              ..._item('s1', tier: 'GOLD', distance: 900),
              'whatsappPhone': '+963944123456',
              'addressDetails': 'بجانب الصيدلية',
            },
          ),
        );
        final store = await repository.store('s1');
        expect(server.requests.single.path, '/api/v1/public/stores/s1');
        expect(store?.id, 's1');
        expect(store?.tier, PartnerTier.gold);
        expect(store?.whatsappPhone, '+963944123456');
        expect(store?.addressDetails, 'بجانب الصيدلية');
        expect(store?.distanceMeters, 900);
      });

      test('sends the position only when both halves are known', () async {
        final (repository, server) = _api((_) => (200, _item('s1')));
        await repository.store('s1', latitude: 33.5, longitude: 36.3);
        await repository.store('s1', latitude: 33.5);
        await repository.store('s1', longitude: 36.3);
        await repository.store('s1');
        expect(server.requests[0].queryParameters, {'lat': 33.5, 'lng': 36.3});
        for (final request in server.requests.skip(1)) {
          expect(request.queryParameters, isEmpty);
        }
      });

      test('STORE_NOT_FOUND is "no such store"', () async {
        final (repository, _) = _api(
          (_) => (404, {'code': 'STORE_NOT_FOUND'}),
        );
        expect(await repository.store('missing'), isNull);
      });

      test('any other failure throws, also a 404 of a server without the '
          'route', () async {
        for (final answer in [
          (500, {'code': 'INTERNAL_ERROR'}),
          (404, {'code': 'NOT_FOUND'}),
          (400, {'code': 'INVALID_QUERY'}),
        ]) {
          final (repository, _) = _api((_) => answer);
          await expectLater(
            repository.store('s1'),
            throwsA(isA<JovxApiException>()),
            reason: '${answer.$1}',
          );
        }
      });
    });

    test('sends the search text, trimmed, as q', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'offset': 0, 'limit': 50, 'items': []}),
      );
      await repository.stores(
        filters: const DirectoryFilters(text: '  غسالة '),
      );
      await repository.stores(filters: const DirectoryFilters(text: '   '));
      expect(server.requests.first.queryParameters['q'], 'غسالة');
      expect(server.requests.last.queryParameters.containsKey('q'), isFalse);
    });

    // The production answer of 2026-12-03, empty fields sent as null. The
    // client refused it until the contract marked those fields nullable.
    test('reads a live answer whose empty fields are null', () async {
      final (repository, _) = _api(
        (_) => (
          200,
          {
            'total': 1,
            'offset': 0,
            'limit': 50,
            'day': '2026-12-03',
            'items': [
              {
                'id': 'e14cbbcf-6daa-415e-9691-cf9479ef3379',
                'name': 'JOVX Test Store',
                'categoryId': '3b1bd836-326f-47ef-bf1e-dde3c3d2e52f',
                'category': 'aaaa',
                'discountPercent': 10.00,
                'tier': 'REGULAR',
                'pointsPercent': 2,
                'logoUrl': null,
                'contactPhone': null,
                'cityId': '9a02d867-c67a-4d6d-9a04-0f25fc93b0e4',
                'cityName': 'الحسكة',
                'addressName': 'تل حجر',
                'addressDetails': null,
                'latitude': null,
                'longitude': null,
                'description': null,
                'hours': [
                  {
                    'weekday': 5,
                    'closed': true,
                    'opensAt': null,
                    'closesAt': null,
                  },
                ],
                'distanceMeters': null,
              },
            ],
          },
        ),
      );
      final page = await repository.stores();
      expect(page.total, 1);
      final store = page.items.single;
      expect(store.name, 'JOVX Test Store');
      expect(store.tier, isNull);
      expect(store.latitude, isNull);
      expect(store.distanceKm, isNull);
    });

    test('reads the featured partners and skips regular ones', () async {
      final (repository, server) = _api(
        (_) => (
          200,
          {
            'items': [
              {
                'storeId': 'g1',
                'name': 'مطعم الشام',
                'category': 'الطعام',
                'discountPercent': 25.00,
                'tier': 'GOLD',
                'pointsPercent': 8,
                'logoUrl': null,
                'cityName': 'دمشق',
                'storeCount': 3,
              },
              {'storeId': 'r1', 'name': 'عادي', 'tier': 'REGULAR'},
            ],
          },
        ),
      );
      final featured = await repository.featured();
      expect(
        server.requests.single.path,
        '/api/v1/public/home/featured-partners',
      );
      expect(server.requests.single.queryParameters['limit'], 6);
      expect(featured, hasLength(1));
      expect(featured.single.store.name, 'مطعم الشام');
      expect(featured.single.store.tier, PartnerTier.gold);
      expect(featured.single.store.discountPercent, 25);
      expect(featured.single.storeCount, 3);
    });

    test('reads the partner id and the rating of stores and featured '
        'partners', () async {
      final (repository, _) = _api(
        (request) => (
          200,
          {
            'total': 2,
            'items': [
              request.path.endsWith('/stores')
                  ? {
                      ..._item('a'),
                      'partnerId': 'p-a',
                      'ratingAverage': 4.5,
                      'ratingCount': 12,
                    }
                  : {
                      'storeId': 'a',
                      'name': 'مطعم',
                      'tier': 'GOLD',
                      'partnerId': 'p-a',
                      'ratingAverage': 4,
                      'ratingCount': 3,
                    },
              // An unrated partner, and a server from before the ratings.
              if (request.path.endsWith('/stores')) ...[
                {
                  ..._item('b'),
                  'partnerId': 'p-b',
                  'ratingAverage': null,
                  'ratingCount': 0,
                },
                _item('c'),
              ],
            ],
          },
        ),
      );
      final stores = (await repository.stores()).items;
      expect(stores.map((s) => s.partnerId), ['p-a', 'p-b', null]);
      expect(stores.map((s) => s.ratingAverage), [4.5, null, null]);
      expect(stores.map((s) => s.ratingCount), [12, 0, 0]);

      final featured = (await repository.featured()).single.store;
      expect(featured.partnerId, 'p-a');
      expect(featured.ratingAverage, 4.0);
      expect(featured.ratingCount, 3);
    });

    test('asks for the featured partners without a position exactly as '
        'before', () async {
      final (repository, server) = _api((_) => (200, {'items': []}));
      await repository.featured();
      await repository.featured(limit: 3);
      // Only one of the two is never sent: the server wants both or neither.
      await repository.featured(limit: 3, latitude: 33.5);
      await repository.featured(limit: 3, longitude: 36.3);
      for (final request in server.requests) {
        expect(request.path, '/api/v1/public/home/featured-partners');
        expect(request.queryParameters.containsKey('lat'), isFalse);
        expect(request.queryParameters.containsKey('lng'), isFalse);
      }
      expect(server.requests.first.queryParameters, {'limit': 6});
      expect(server.requests[1].queryParameters, {'limit': 3});
      expect(server.requests[2].queryParameters, {'limit': 3});
    });

    test('sends the position of the member with the featured partners and '
        'reads the distance', () async {
      final (repository, server) = _api(
        (_) => (
          200,
          {
            'items': [
              {
                'storeId': 'g1',
                'name': 'مطعم الشام',
                'tier': 'GOLD',
                'storeCount': 2,
                'distanceMeters': 1200,
              },
              // No store of this partner has a map point: no distance.
              {
                'storeId': 'g2',
                'name': 'مطعم الريف',
                'tier': 'GOLD',
                'distanceMeters': null,
              },
              {'storeId': 'g3', 'name': 'مطعم النور', 'tier': 'GOLD'},
            ],
          },
        ),
      );
      final featured = await repository.featured(
        limit: 3,
        latitude: 33.5,
        longitude: 36.3,
      );
      expect(server.requests.single.queryParameters, {
        'limit': 3,
        'lat': 33.5,
        'lng': 36.3,
      });
      expect(featured.map((f) => f.store.distanceKm), [1.2, null, null]);
      // The store still has no address or pin of its own: the partner page
      // looks its stores up as before.
      final store = featured.first.store;
      expect(store.latitude, isNull);
      expect(store.longitude, isNull);
      expect(store.hasLocation, isFalse);
      expect(store.addressName, isEmpty);
    });

    test('an older server has no featured partners', () async {
      final (repository, _) = _api((_) => (404, {'code': 'NOT_FOUND'}));
      expect(await repository.featured(), isEmpty);
    });

    test('the favorites are asked of the member\'s route, with every other '
        'filter', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'offset': 0, 'limit': 50, 'items': []}),
      );
      await repository.stores(
        latitude: 33.5,
        longitude: 36.3,
        filters: const DirectoryFilters(
          text: ' غسالة ',
          categoryId: 'c-1',
          tier: DirectoryTierFilter.featured,
          sort: DirectorySort.discount,
          favouritesOnly: true,
        ),
      );
      final request = server.requests.single;
      expect(request.path, '/api/v1/member/stores');
      expect(request.queryParameters, {
        'q': 'غسالة',
        'categoryId': 'c-1',
        'tier': 'FEATURED',
        'sort': 'DISCOUNT_DESC',
        'favouritesOnly': true,
        'lat': 33.5,
        'lng': 36.3,
        'offset': 0,
        'limit': 50,
      });
    });

    test('the favorites in the server\'s default order send no sort', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'offset': 0, 'limit': 50, 'items': []}),
      );
      await repository.stores(
        filters: const DirectoryFilters(favouritesOnly: true),
      );
      final query = server.requests.single.queryParameters;
      expect(query['favouritesOnly'], true);
      expect(query.containsKey('sort'), isFalse);
    });

    test('without the favorites the public route is used, and it is never '
        'told about them', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'offset': 0, 'limit': 50, 'items': []}),
      );
      await repository.stores(
        filters: const DirectoryFilters(tier: DirectoryTierFilter.featured),
      );
      final request = server.requests.single;
      expect(request.path, '/api/v1/public/stores');
      expect(request.queryParameters.containsKey('favouritesOnly'), isFalse);
    });

    test(
      'the favorites list keeps the page and total of the member\'s route',
      () async {
        final (repository, _) = _api(
          (_) => (
            200,
            {
              'total': 1,
              'offset': 0,
              'limit': 50,
              'items': [
                {..._item('a'), 'partnerId': 'p-a', 'favourite': true},
              ],
            },
          ),
        );
        final page = await repository.stores(
          filters: const DirectoryFilters(favouritesOnly: true),
        );
        expect(page.total, 1);
        expect(page.items.single.partnerId, 'p-a');
      },
    );

    test('a session that ended on the favorites route is a failure, not "no '
        'directory"', () async {
      final (repository, _) = _api((_) => (401, {'code': 'UNAUTHENTICATED'}));
      await expectLater(
        repository.stores(
          filters: const DirectoryFilters(favouritesOnly: true),
        ),
        throwsA(
          isA<JovxApiException>().having(
            (e) => e.code,
            'code',
            'AUTH_REQUIRED',
          ),
        ),
      );
      // The public route still reads 401 as an older server.
      await expectLater(
        repository.stores(),
        throwsA(isA<PartnerDirectoryUnavailable>()),
      );
    });

    test('sends no location when only half of it is known', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'items': <Object>[]}),
      );
      await repository.stores(latitude: 33.5);
      final query = server.requests.single.queryParameters;
      expect(query.containsKey('lat'), isFalse);
      expect(query.containsKey('lng'), isFalse);
    });

    test('sends the category, tier and order', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'offset': 0, 'limit': 50, 'items': []}),
      );
      await repository.stores(
        latitude: 33.5,
        longitude: 36.3,
        filters: const DirectoryFilters(
          categoryId: 'c-1',
          tier: DirectoryTierFilter.featured,
          sort: DirectorySort.nearest,
        ),
      );
      final query = server.requests.single.queryParameters;
      expect(query['categoryId'], 'c-1');
      expect(query['tier'], 'FEATURED');
      expect(query['sort'], 'NEAREST');
      expect(query.containsKey('openNow'), isFalse);
    });

    test('asks no nearest order without a location', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'offset': 0, 'limit': 50, 'items': []}),
      );
      await repository.stores(
        filters: const DirectoryFilters(sort: DirectorySort.nearest),
      );
      await repository.stores(
        filters: const DirectoryFilters(sort: DirectorySort.discount),
      );
      expect(
        server.requests.first.queryParameters.containsKey('sort'),
        isFalse,
      );
      expect(server.requests.last.queryParameters['sort'], 'DISCOUNT_DESC');
    });

    test('asks for the page size it is given, no more than the server '
        'allows', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'offset': 0, 'limit': 20, 'items': []}),
      );
      await repository.stores(limit: 20, offset: 40);
      await repository.stores(limit: 1);
      await repository.stores(limit: 500);
      await repository.stores();
      expect(server.requests.map((r) => r.queryParameters['limit']), [
        20,
        1,
        50,
        50,
      ]);
      expect(server.requests.first.queryParameters['offset'], 40);
    });

    // The random order belongs to the page's original state alone.
    group('the random order', () {
      const seed = 123456;
      final table =
          <
            ({
              String name,
              DirectoryFilters filters,
              int? seed,
              String path,
              String? sort,
              bool sendsSeed,
            })
          >[
            (
              name: 'the original state with a seed',
              filters: const DirectoryFilters(),
              seed: seed,
              path: '/api/v1/public/stores',
              sort: 'RANDOM',
              sendsSeed: true,
            ),
            (
              name: 'the original state with the smallest seed',
              filters: const DirectoryFilters(),
              seed: 0,
              path: '/api/v1/public/stores',
              sort: 'RANDOM',
              sendsSeed: true,
            ),
            (
              name: 'the original state with the largest seed',
              filters: const DirectoryFilters(),
              seed: DirectoryFilters.maxSeed,
              path: '/api/v1/public/stores',
              sort: 'RANDOM',
              sendsSeed: true,
            ),
            (
              name: 'the original state asked without a seed (a lookup)',
              filters: const DirectoryFilters(),
              seed: null,
              path: '/api/v1/public/stores',
              sort: null,
              sendsSeed: false,
            ),
            (
              name: 'a search text, blanks only, is still the original state',
              filters: const DirectoryFilters(text: '   '),
              seed: seed,
              path: '/api/v1/public/stores',
              sort: 'RANDOM',
              sendsSeed: true,
            ),
            (
              name: 'a category',
              filters: const DirectoryFilters(categoryId: 'c-1'),
              seed: seed,
              path: '/api/v1/public/stores',
              sort: null,
              sendsSeed: false,
            ),
            (
              name: 'a search text',
              filters: const DirectoryFilters(text: 'غسالة'),
              seed: seed,
              path: '/api/v1/public/stores',
              sort: null,
              sendsSeed: false,
            ),
            (
              name: 'the featured chip',
              filters: const DirectoryFilters(
                tier: DirectoryTierFilter.featured,
              ),
              seed: seed,
              path: '/api/v1/public/stores',
              sort: null,
              sendsSeed: false,
            ),
            (
              name: 'the favorites only (the member route)',
              filters: const DirectoryFilters(favouritesOnly: true),
              seed: seed,
              path: '/api/v1/member/stores',
              sort: null,
              sendsSeed: false,
            ),
            (
              name: 'the nearest order',
              filters: const DirectoryFilters(sort: DirectorySort.nearest),
              seed: seed,
              path: '/api/v1/public/stores',
              sort: 'NEAREST',
              sendsSeed: false,
            ),
            (
              name: 'the discount order',
              filters: const DirectoryFilters(sort: DirectorySort.discount),
              seed: seed,
              path: '/api/v1/public/stores',
              sort: 'DISCOUNT_DESC',
              sendsSeed: false,
            ),
          ];

      for (final row in table) {
        test(row.name, () async {
          final (repository, server) = _api(
            (_) => (200, {'total': 0, 'offset': 0, 'limit': 20, 'items': []}),
          );
          await repository.stores(
            latitude: 33.5,
            longitude: 36.3,
            seed: row.seed,
            filters: row.filters,
          );
          final request = server.requests.single;
          expect(request.path, row.path);
          expect(request.queryParameters['sort'], row.sort);
          expect(
            request.queryParameters.containsKey('seed'),
            row.sendsSeed,
            reason: 'the seed goes with RANDOM and with nothing else',
          );
          if (row.sendsSeed) expect(request.queryParameters['seed'], row.seed);
        });
      }

      test('a seed the server would refuse is not sent', () async {
        final (repository, server) = _api(
          (_) => (200, {'total': 0, 'offset': 0, 'limit': 20, 'items': []}),
        );
        for (final bad in [-1, DirectoryFilters.maxSeed + 1]) {
          await expectLater(
            repository.stores(seed: bad),
            throwsA(isA<RangeError>()),
          );
        }
        expect(server.requests, isEmpty);
      });

      test('only the original state is the random listing, and only the '
          'default sort of the others is tier ordered', () {
        expect(const DirectoryFilters().isRandomListing, isTrue);
        expect(const DirectoryFilters().isTierOrdered, isFalse);
        for (final filters in [
          const DirectoryFilters(categoryId: 'c'),
          const DirectoryFilters(text: 'x'),
          const DirectoryFilters(tier: DirectoryTierFilter.featured),
          const DirectoryFilters(favouritesOnly: true),
        ]) {
          expect(filters.isRandomListing, isFalse, reason: '$filters');
          expect(filters.isTierOrdered, isTrue, reason: '$filters');
        }
        for (final sort in [DirectorySort.nearest, DirectorySort.discount]) {
          expect(DirectoryFilters(sort: sort).isRandomListing, isFalse);
          expect(DirectoryFilters(sort: sort).isTierOrdered, isFalse);
          expect(
            DirectoryFilters(sort: sort, categoryId: 'c').isTierOrdered,
            isFalse,
          );
        }
      });
    });

    test('reads the categories and completes their icon address', () async {
      final (repository, server) = _api(
        (_) => (
          200,
          {
            'items': [
              {
                'id': 'c-1',
                'name': ' الطعام ',
                'iconUrl': '/media/food.png',
                'storeCount': 4,
              },
              {'id': 'c-2', 'name': 'الصحة', 'storeCount': 1},
            ],
          },
        ),
      );
      final categories = await repository.categories();
      expect(server.requests.single.path, '/api/v1/public/store-categories');
      expect(categories.map((c) => c.name), ['الطعام', 'الصحة']);
      expect(categories.first.iconUrl, 'http://test/media/food.png');
      expect(categories.first.storeCount, 4);
      expect(categories.last.iconUrl, isNull);
    });

    test('an older server has no categories', () async {
      final (repository, _) = _api((_) => (404, {'code': 'NOT_FOUND'}));
      expect(await repository.categories(), isEmpty);
    });

    for (final status in [401, 403, 404, 405]) {
      test('a server answering $status has no directory', () async {
        final (repository, _) = _api(
          (_) => (status, {'code': 'NOT_FOUND', 'message': 'No route'}),
        );
        await expectLater(
          repository.stores(),
          throwsA(isA<PartnerDirectoryUnavailable>()),
        );
      });
    }
  });

  group('entries', () {
    test('keep the server order and use the matching legacy partner', () {
      final entries = directoryEntries(
        [
          _store('s1', tier: PartnerTier.gold),
          _store('s2', tier: PartnerTier.silver),
          _store('s3'),
        ],
        [
          _legacy('p1', 'مطعم', branches: ['s1']),
          _legacy('p3', 'متجر s3'),
        ],
      );
      expect(entries.map((e) => e.partner.id), ['p1', 's2', 'p3']);
      expect(entries.map((e) => e.tier), [
        PartnerTier.gold,
        PartnerTier.silver,
        null,
      ]);
      // Without a legacy partner the card is built from the store itself.
      expect(entries[1].partner.name, 'متجر s2');
      expect(entries[1].partner.branches.single.latitude, 33.5);
    });

    test('the store\'s own logo and links win over the old catalog\'s; empty ones keep it', () {
      final withOwn = DirectoryStore(
        id: 's1',
        name: 'متجر s1',
        logoUrl: 'https://img.test/spring.jpg',
        instagramUrl: 'https://instagram.com/amal',
        websiteUrl: 'https://amal.sy',
      );
      final entries = directoryEntries(
        [withOwn, _store('s2')],
        [
          _legacy('p1', 'مطعم', branches: ['s1']),
          _legacy('p2', 'مطعم 2', branches: ['s2']),
        ],
      );
      expect(entries[0].partner.imageUrl, 'https://img.test/spring.jpg');
      expect(entries[0].partner.instagramUrl, 'https://instagram.com/amal');
      expect(entries[0].partner.facebookUrl, isEmpty);
      expect(entries[0].partner.websiteUrl, 'https://amal.sy');
      // A store that has none leaves the old catalog's picture alone.
      expect(entries[1].partner.imageUrl, 'https://example.test/p2.jpg');
      // Without an old partner the card is built from the store, links included.
      final alone = directoryEntries([withOwn], const []);
      expect(alone.single.partner.imageUrl, 'https://img.test/spring.jpg');
      expect(alone.single.partner.websiteUrl, 'https://amal.sy');
    });

    test('stores of one partner become one entry at the nearest distance', () {
      final entries = directoryEntries(
        [_store('s1', distance: 4000), _store('s2', distance: 900)],
        [
          _legacy('p1', 'مطعم', branches: ['s1', 's2']),
        ],
      );
      expect(entries.single.distanceKm, .9);
      expect(entries.single.storeIds, [
        's1',
        's2',
      ], reason: "the card's page lists the products of both stores");
    });

    test('a store arriving with a later page joins the card of its partner '
        'and moves no card', () {
      final legacy = [
        _legacy('p1', 'مطعم', branches: ['s1', 's2']),
      ];
      final first = directoryEntries([
        _store('s1'),
        _store('x'),
        _store('y'),
      ], legacy);
      // The second page brings another store of the first card's partner.
      final both = directoryEntries([
        _store('s1'),
        _store('x'),
        _store('y'),
        _store('s2'),
      ], legacy);
      expect(first.map((e) => e.partner.id), ['p1', 'x', 'y']);
      expect(both.map((e) => e.partner.id), ['p1', 'x', 'y']);
      expect(both.first.storeIds, ['s1', 's2']);
    });

    test('stores of two Spring partners on one card name no partner and '
        'show no rating', () {
      final entries = directoryEntries(
        [
          _store('s1', partnerId: 'spA', average: 4.5, ratings: 12),
          _store('s2', partnerId: 'spB', average: 2, ratings: 3),
          // A later store of the first partner does not bring it back.
          _store('s3', partnerId: 'spA', average: 4.5, ratings: 12),
          _store('s4', partnerId: 'spC', average: 5, ratings: 1),
        ],
        [
          _legacy('p1', 'مطعم', branches: ['s1', 's2', 's3']),
        ],
      );
      expect(entries.map((e) => e.partner.id), ['p1', 's4']);
      expect(entries.first.partnerId, isNull);
      expect(entries.first.ratingAverage, isNull);
      expect(entries.first.ratingCount, 0);
      expect(entries.last.partnerId, 'spC');
      expect(entries.last.ratingCount, 1);
    });

    test('carry the Spring partner id and the rating, once per partner', () {
      final entries = directoryEntries(
        [
          _store('s1'),
          _store('s2', partnerId: 'sp1', average: 4.5, ratings: 12),
          _store('s3', partnerId: 'sp1', average: 4.5, ratings: 12),
          _store('s4', partnerId: 'sp4'),
          _store('s5'),
        ],
        [
          _legacy('p1', 'مطعم', branches: ['s1', 's2', 's3']),
        ],
      );
      expect(entries.map((e) => e.partner.id), ['p1', 's4', 's5']);
      expect(entries.map((e) => e.partnerId), ['sp1', 'sp4', null]);
      expect(entries.map((e) => e.ratingAverage), [4.5, null, null]);
      expect(entries.map((e) => e.ratingCount), [12, 0, 0]);
    });
  });

  group('controller', () {
    late DateTime now;
    var nextSeed = 0;
    final seedsMade = <int>[];

    setUp(() {
      now = DateTime(2026, 12, 14, 10);
      nextSeed = 100;
      seedsMade.clear();
    });

    PartnerDirectoryController build(PartnerDirectoryRepository repository) =>
        PartnerDirectoryController(
          repository,
          randomSeed: () {
            seedsMade.add(nextSeed);
            return nextSeed++;
          },
          clock: () => now,
        );

    List<DirectoryStore> numbered(int count, {String prefix = 's'}) => [
      for (var i = 0; i < count; i++)
        _store('$prefix${i.toString().padLeft(2, '0')}', partnerId: 'p$i'),
    ];

    List<String> ids(PartnerDirectoryController controller) => [
      for (final store in controller.shown!) store.id,
    ];

    test('the first page, then the next with the same seed and the right '
        'offset, then it stops at the total', () async {
      final repository = _Directory([DirectoryPage(numbered(45), total: 45)]);
      final controller = build(repository);
      await controller.load(latitude: 1, longitude: 2);
      expect(controller.ready, isTrue);
      expect(controller.shown, hasLength(20));
      expect(controller.hasMore, isTrue);
      expect(controller.fullyLoaded, isFalse);
      expect(controller.loadedFor(1, 2), isTrue);
      expect(controller.loadedFor(null, null), isFalse);

      await controller.loadMore();
      expect(controller.shown, hasLength(40));
      await controller.loadMore();
      expect(controller.shown, hasLength(45));
      expect(controller.hasMore, isFalse);
      expect(controller.fullyLoaded, isTrue);
      // Nothing more is asked once everything is there.
      await controller.loadMore();

      final pages = repository.pageCalls;
      expect(pages.map((call) => call.offset), [0, 20, 40]);
      expect(pages.map((call) => call.limit), [20, 20, 20]);
      expect(pages.map((call) => call.seed).toSet(), {100});
      expect(seedsMade, [100]);
      expect(pages.every((call) => call.latitude == 1), isTrue);
      // Seed 100 turns the server's 45 stores by ten, for every page.
      final all = [for (final s in numbered(45)) s.id];
      expect(ids(controller), [...all.skip(10), ...all.take(10)]);
    });

    test('a page asks for no more while one is on its way', () async {
      final repository = _Directory([DirectoryPage(numbered(45), total: 45)])
        ..pageHolds[20] = Completer<void>();
      final controller = build(repository);
      await controller.load();
      final first = controller.loadMore();
      final second = controller.loadMore();
      expect(controller.loadingMore, isTrue);
      repository.pageHolds[20]!.complete();
      await Future.wait([first, second]);
      expect(controller.loadingMore, isFalse);
      expect(repository.pageCalls.map((call) => call.offset), [0, 20]);
      expect(controller.shown, hasLength(40));
    });

    test('a failed page says so, keeps what is shown, and its retry asks the '
        'same page again with the same seed', () async {
      final repository = _Directory([DirectoryPage(numbered(45), total: 45)])
        ..failOffsets.add(20);
      final controller = build(repository);
      await controller.load();
      await controller.loadMore();
      expect(controller.moreFailed, isTrue);
      expect(controller.loadingMore, isFalse);
      expect(controller.shown, hasLength(20));
      expect(controller.hasMore, isTrue);

      await controller.loadMore();
      expect(controller.moreFailed, isFalse);
      expect(controller.shown, hasLength(40));
      expect(repository.pageCalls.map((c) => (c.offset, c.seed)), [
        (0, 100),
        (20, 100),
        (20, 100),
      ]);
    });

    test('a failed first page says so; the page keeps the legacy list until '
        'a first page has come', () async {
      final repository = _Directory(const [])..failOffsets.add(0);
      final controller = build(repository);
      await controller.load();
      expect(controller.status, PartnerDirectoryStatus.failed);
      expect(controller.listFailed, isTrue);
      expect(controller.shown, isNull);
      expect(controller.loading, isFalse);

      await controller.load();
      expect(controller.ready, isTrue);
      expect(controller.listFailed, isFalse);
    });

    test('a refresh that fails leaves what is shown', () async {
      final repository = _Directory([DirectoryPage(numbered(3), total: 3)]);
      final controller = build(repository);
      await controller.load();
      repository.failOffsets.add(0);
      await controller.load(refresh: true);
      expect(controller.ready, isTrue);
      expect(controller.listFailed, isFalse);
      expect(controller.shown, hasLength(3));
    });

    test('an older server leaves it unavailable and asks no more', () async {
      final repository = _Directory(const [], unavailable: true);
      final controller = build(repository);
      await controller.load();
      await controller.load();
      expect(controller.status, PartnerDirectoryStatus.unavailable);
      expect(repository.asked, hasLength(1));
      await controller.loadMore();
      expect(repository.pageCalls, hasLength(1));
    });

    test('a pull to refresh starts the random list again with a new seed, '
        'keeping the old one on screen until the new first page', () async {
      final repository = _Directory([DirectoryPage(numbered(5), total: 5)]);
      final controller = build(repository);
      await controller.load();
      expect(ids(controller), ['s00', 's01', 's02', 's03', 's04']);

      repository.pageHolds[0] = Completer<void>();
      final refreshing = controller.load(refresh: true);
      expect(controller.loading, isTrue);
      expect(ids(controller), ['s00', 's01', 's02', 's03', 's04']);
      repository.pageHolds[0]!.complete();
      await refreshing;
      // Seed 101 turns the server's list by one.
      expect(ids(controller), ['s01', 's02', 's03', 's04', 's00']);
      expect(seedsMade, [100, 101]);
      expect(repository.pageCalls.map((c) => c.seed), [100, 101]);
    });

    test('a new location starts the list again, and the featured count is '
        'asked only by the first load and by a refresh', () async {
      final repository = _Directory([
        DirectoryPage([
          _store('a', tier: PartnerTier.gold),
          _store('b'),
        ], total: 2),
      ]);
      final controller = build(repository);
      await controller.load();
      await pumpEventQueue();
      expect(controller.featuredCount, 1);
      expect(repository.probes, hasLength(1));
      expect(repository.probes.single.offset, 0);
      expect(
        repository.probes.single.filters,
        const DirectoryFilters(tier: DirectoryTierFilter.featured),
      );

      await controller.load(latitude: 1, longitude: 2);
      await pumpEventQueue();
      expect(repository.probes, hasLength(1));
      expect(repository.pageCalls.last.latitude, 1);

      await controller.load(latitude: 1, longitude: 2, refresh: true);
      await pumpEventQueue();
      expect(repository.probes, hasLength(2));
    });

    test(
      'the count of all stores is the total of the unfiltered list',
      () async {
        final repository = _Directory([DirectoryPage(numbered(45), total: 45)]);
        final controller = build(repository);
        expect(controller.allCount, isNull);
        await controller.load();
        expect(controller.allCount, 45, reason: 'known with the first page');
        await controller.apply(const DirectoryFilters(categoryId: 'الطعام'));
        expect(
          controller.allCount,
          45,
          reason: 'a category does not change it',
        );
      },
    );

    test(
      'a search keeps the server matches and leaves the list alone',
      () async {
        final repository = _Directory(
          [
            DirectoryPage([_store('a'), _store('b')], total: 2),
          ],
          searches: {
            'غسالة': [_store('b')],
          },
        );
        final controller = build(repository);
        await controller.load(latitude: 1, longitude: 2);
        await controller.search('  غسالة ');
        expect(repository.searched, ['غسالة']);
        expect(controller.filters.text, 'غسالة');
        expect(ids(controller), ['b']);

        // Back to the random list within five seconds: what it was, no request.
        await controller.search('');
        expect(controller.filters.isRandomListing, isTrue);
        expect(ids(controller), ['a', 'b']);
        expect(repository.searched, hasLength(1));
        expect(repository.asked, hasLength(1));
      },
    );

    test('only the answer to the latest request is kept', () async {
      final repository = _Directory(
        const [],
        searches: {
          'غس': [_store('a')],
          'غسالة': [_store('b')],
        },
      )..holds = {'غس': Completer<void>()};
      final controller = build(repository);
      final first = controller.search('غس');
      await controller.search('غسالة');
      repository.holds!['غس']!.complete();
      await first;
      expect(controller.filters.text, 'غسالة');
      expect(ids(controller), ['b']);
      expect(controller.loading, isFalse);
    });

    test('a filter change while a page is on its way drops the late page, '
        'and so does a refresh', () async {
      final repository = _Directory(
        [DirectoryPage(numbered(45), total: 45)],
        searches: {
          'x': [_store('x1'), _store('x2')],
        },
      )..pageHolds[20] = Completer<void>();
      final controller = build(repository);
      await controller.load();

      final late = controller.loadMore();
      expect(controller.loadingMore, isTrue);
      await controller.search('x');
      expect(controller.loadingMore, isFalse);
      repository.pageHolds[20]!.complete();
      await late;
      expect(ids(controller), ['x1', 'x2'], reason: 'the late page is gone');
      expect(controller.hasMore, isFalse);

      // The same for a refresh while a page of the random list is on its way.
      await controller.search('');
      await controller.load();
      repository.pageHolds[20] = Completer<void>();
      final later = controller.loadMore();
      final refreshed = controller.load(refresh: true);
      repository.pageHolds[20]!.complete();
      await Future.wait([later, refreshed]);
      expect(controller.shown, hasLength(20));
      expect(controller.loadingMore, isFalse);
      expect(controller.moreFailed, isFalse);
    });

    test(
      'a first page of older filters, or of an older seed, is dropped',
      () async {
        final repository = _Directory([DirectoryPage(numbered(30), total: 30)]);
        final controller = build(repository);
        await controller.load();
        final older = Completer<void>(), newer = Completer<void>();
        repository.pageHolds[0] = older;
        final slow = controller.load(refresh: true); // seed 101
        repository.pageHolds[0] = newer;
        final fast = controller.load(refresh: true); // seed 102
        // The newer answer comes first, then the older one: it is dropped.
        newer.complete();
        await fast;
        expect(ids(controller).first, 's12', reason: 'seed 102, 30 stores');
        older.complete();
        await slow;
        expect(seedsMade, [100, 101, 102]);
        expect(ids(controller).first, 's12', reason: 'the newer seed stays');
        expect(controller.loading, isFalse);
      },
    );

    test('a text longer than the server accepts is cut', () async {
      final repository = _Directory(const []);
      final controller = build(repository);
      await controller.search('ب' * 150);
      expect(
        repository.searched.single.length,
        PartnerDirectoryRepository.maxQueryLength,
      );
    });

    test('loads the categories once, with the first list', () async {
      final repository = _Directory(
        [
          DirectoryPage([_store('a')], total: 1),
        ],
        categoryList: const [StoreCategory(id: 'c', name: 'الطعام')],
      );
      final controller = build(repository);
      await controller.load();
      await pumpEventQueue();
      await controller.load(latitude: 1, longitude: 2);
      expect(controller.categories.single.name, 'الطعام');
      expect(repository.categoriesAsked, 1);
    });

    test(
      'filters chosen before a new location are asked again for it',
      () async {
        final repository = _Directory([
          DirectoryPage([
            _store('far', distance: 9000),
            _store('near', distance: 100),
          ], total: 2),
        ]);
        final controller = build(repository);
        await controller.load();
        await controller.apply(
          const DirectoryFilters(sort: DirectorySort.nearest),
        );
        expect(repository.applied.last.$2, isNull);

        await controller.load(latitude: 1, longitude: 2);
        expect(repository.applied.last.$2, 1);
        expect(ids(controller), ['near', 'far']);
      },
    );

    test(
      'filters chosen before the first list came are the first list',
      () async {
        final repository = _Directory([
          DirectoryPage([
            _store('a'),
            _store('b', tier: PartnerTier.gold),
          ], total: 2),
        ]);
        final controller = build(repository);
        final request = controller.apply(
          const DirectoryFilters(tier: DirectoryTierFilter.featured),
        );
        await controller.load();
        await request;
        expect(controller.ready, isTrue);
        expect(ids(controller), ['b']);
        expect(controller.filters.tier, DirectoryTierFilter.featured);
      },
    );

    test('the favorites switch is part of the filters', () {
      const filters = DirectoryFilters();
      expect(filters.isRandomListing, isTrue);
      final mine = filters.copyWith(favouritesOnly: true);
      expect(mine.favouritesOnly, isTrue);
      expect(mine.isRandomListing, isFalse);
      expect(mine, isNot(filters));
      expect(mine, const DirectoryFilters(favouritesOnly: true));
      expect(
        mine.hashCode,
        const DirectoryFilters(favouritesOnly: true).hashCode,
      );
      expect(mine.copyWith(text: 'x').favouritesOnly, isTrue);
      expect(mine.copyWith(favouritesOnly: false), filters);
    });

    test(
      "the favorites are the server's list, and reset leaves them",
      () async {
        final repository = _Directory(
          [
            DirectoryPage([
              _store('a', partnerId: 'p-a'),
              _store('b', partnerId: 'p-b'),
            ], total: 2),
          ],
          favouritePartners: {'p-b'},
        );
        final controller = build(repository);
        await controller.load();
        await controller.apply(const DirectoryFilters(favouritesOnly: true));
        expect(repository.applied.last.$1.favouritesOnly, isTrue);
        expect(ids(controller), ['b']);

        await controller.reset();
        expect(controller.filters.favouritesOnly, isFalse);
        expect(ids(controller), ['a', 'b']);
      },
    );

    test('a partner switched off leaves the favorites list only, and the '
        'next page starts where the server\'s shorter list does', () async {
      final repository = _Directory(
        [
          DirectoryPage([
            for (var i = 0; i < 25; i++) _store('a$i', partnerId: 'p-a'),
            _store('b', partnerId: 'p-b'),
            for (var i = 0; i < 4; i++) _store('c$i', partnerId: 'p-c'),
          ], total: 30),
        ],
        favouritePartners: {'p-a', 'p-b', 'p-c'},
      );
      final controller = build(repository);
      await controller.load();
      controller.leaveFavourites('p-a');
      expect(controller.shown, hasLength(20), reason: 'not a favorites list');

      await controller.apply(const DirectoryFilters(favouritesOnly: true));
      expect(controller.shown, hasLength(20));
      final asked = repository.applied.length;
      controller.leaveFavourites('p-a');
      expect(controller.shown, isEmpty, reason: 'all twenty shown were p-a');
      expect(repository.applied, hasLength(asked));
      controller.leaveFavourites('unknown');

      // The server's list lost the 20 stores of p-a that were shown: its next
      // page starts at the offset 0 again.
      await controller.loadMore();
      expect(repository.applied.last.$1.favouritesOnly, isTrue);
      expect(repository.pageCalls.last.offset, 0);
    });

    test('reset shows the whole list', () async {
      final repository = _Directory([
        DirectoryPage([
          _store('a'),
          _store('b', tier: PartnerTier.gold),
        ], total: 2),
      ]);
      final controller = build(repository);
      await controller.load();
      await controller.apply(
        const DirectoryFilters(tier: DirectoryTierFilter.featured),
      );
      expect(ids(controller), ['b']);
      await controller.reset();
      expect(ids(controller), ['a', 'b']);
    });

    test('a store already shown is not shown twice when the order moves '
        'between pages', () async {
      final shifting = _Shifting();
      final controller = build(shifting);
      await controller.load();
      await controller.loadMore();
      expect(ids(controller), ['a', 'b', 'c']);
      expect(controller.fullyLoaded, isTrue);
    });

    group('away and back', () {
      Future<(_Directory, PartnerDirectoryController)> loaded() async {
        final repository = _Directory([
          DirectoryPage(numbered(10), total: 10),
        ], categoryList: const []);
        final controller = build(repository);
        await controller.load();
        return (repository, controller);
      }

      test('back to the random list within five seconds keeps the same '
          'results without a request; after six it has a new seed', () async {
        final (repository, controller) = await loaded();
        final before = repository.pageCalls.length;

        await controller.apply(const DirectoryFilters(categoryId: 'الطعام'));
        now = now.add(const Duration(seconds: 5));
        await controller.apply(const DirectoryFilters());
        expect(
          repository.pageCalls.length,
          before + 1,
          reason: 'the chip only',
        );
        expect(ids(controller).first, 's00');
        expect(seedsMade, [100]);

        await controller.apply(const DirectoryFilters(categoryId: 'الطعام'));
        now = now.add(const Duration(seconds: 6));
        await controller.apply(const DirectoryFilters());
        expect(seedsMade, [100, 101]);
        expect(repository.pageCalls.last.seed, 101);
        expect(ids(controller).first, 's01', reason: 'a new order');
      });

      test(
        'the time is counted from leaving the list, not from loading it',
        () async {
          final (repository, controller) = await loaded();
          now = now.add(const Duration(minutes: 10)); // reading it
          await controller.apply(const DirectoryFilters(categoryId: 'الطعام'));
          now = now.add(const Duration(seconds: 3));
          final before = repository.pageCalls.length;
          await controller.apply(const DirectoryFilters());
          expect(repository.pageCalls.length, before);
          expect(seedsMade, [100]);
        },
      );

      test(
        'nothing kept (the page started on another list) is asked for',
        () async {
          final repository = _Directory([
            DirectoryPage(numbered(10), total: 10),
          ]);
          final controller = build(repository);
          await controller.apply(
            const DirectoryFilters(tier: DirectoryTierFilter.featured),
          );
          expect(seedsMade, isEmpty);
          await controller.apply(const DirectoryFilters());
          expect(seedsMade, [100]);
          expect(controller.ready, isTrue);
        },
      );

      test(
        'only the random list is kept: another list is asked again',
        () async {
          final (repository, controller) = await loaded();
          await controller.apply(const DirectoryFilters(categoryId: 'الطعام'));
          await controller.apply(
            const DirectoryFilters(sort: DirectorySort.discount),
          );
          final before = repository.pageCalls.length;
          await controller.apply(const DirectoryFilters(categoryId: 'الطعام'));
          expect(repository.pageCalls.length, before + 1);
        },
      );

      test('the tab hidden for four seconds: no request; for six: one, with '
          'a new seed', () async {
        final (repository, controller) = await loaded();
        final before = repository.pageCalls.length;

        controller.leave();
        now = now.add(const Duration(seconds: 4));
        await controller.resume();
        expect(repository.pageCalls.length, before);
        expect(seedsMade, [100]);

        controller.leave();
        now = now.add(const Duration(seconds: 6));
        await controller.resume();
        expect(repository.pageCalls.length, before + 1);
        expect(repository.pageCalls.last.seed, 101);
        expect(repository.pageCalls.last.offset, 0);
        expect(repository.pageCalls.last.filters, const DirectoryFilters());
        expect(ids(controller).first, 's01');
      });

      test('leaving from another list goes back to the original state at '
          'once and asks nothing while away', () async {
        final (repository, controller) = await loaded();
        await controller.apply(const DirectoryFilters(categoryId: 'الطعام'));
        final before = repository.pageCalls.length;
        controller.leave();
        expect(controller.filters, const DirectoryFilters());
        expect(repository.pageCalls.length, before);
        // Back within five seconds of leaving the random list: the same one.
        await controller.resume();
        expect(repository.pageCalls.length, before);
        expect(ids(controller), [for (final s in numbered(10)) s.id]);
      });

      test('away from another list for longer, the random list comes with a '
          'new seed, once', () async {
        final (repository, controller) = await loaded();
        await controller.apply(const DirectoryFilters(categoryId: 'الطعام'));
        now = now.add(const Duration(minutes: 1));
        controller.leave();
        final before = repository.pageCalls.length;
        now = now.add(const Duration(seconds: 1));
        await controller.resume();
        expect(repository.pageCalls.length, before + 1);
        expect(repository.pageCalls.last.seed, 101);
        expect(controller.filters, const DirectoryFilters());
      });

      test('a list asked for while the tab was away is not asked again when '
          'it is back', () async {
        final (repository, controller) = await loaded();
        controller.leave();
        now = now.add(const Duration(minutes: 1));
        await controller.apply(
          const DirectoryFilters(tier: DirectoryTierFilter.featured),
        );
        final before = repository.pageCalls.length;
        await controller.resume();
        expect(repository.pageCalls.length, before);
        expect(controller.filters.tier, DirectoryTierFilter.featured);
      });

      test(
        'a first page that failed is asked again when the tab is back',
        () async {
          final repository = _Directory([
            DirectoryPage(numbered(10), total: 10),
          ])..failOffsets.add(0);
          final controller = build(repository);
          await controller.load();
          expect(controller.status, PartnerDirectoryStatus.failed);
          controller.leave();
          await controller.resume();
          expect(controller.ready, isTrue);
          expect(controller.shown, hasLength(10));
        },
      );
    });
  });

  group('partners page', () {
    /// The page's clock, and the seeds it makes: 0 for the first random
    /// listing, then 1, 2 ... (the fake server turns its list by the seed, so
    /// seed 0 is the default order).
    late DateTime now;
    var nextSeed = 0;
    late PartnerDirectoryController listing;

    setUp(() {
      now = DateTime(2026, 12, 14, 10);
      nextSeed = 0;
    });

    Future<_GuestController> pump(
      WidgetTester tester,
      PartnerDirectoryRepository repo, {
      double width = 390,
      double height = 1400,
      double textScale = 1,
      (double, double)? location,
      ValueListenable<int>? activeTab,
      bool signedIn = false,
      PartnerFavouritesRepository? favourites,
      List<PartnerSummary> legacy = const [],
    }) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (_) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      tester.view.physicalSize = Size(width, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = _GuestController(favourites)..signedIn = signedIn;
      addTearDown(controller.dispose);
      if (legacy.isNotEmpty) {
        controller.catalog = PublicCatalog(
          partners: legacy,
          membershipPrice: 0,
        );
      }
      listing = PartnerDirectoryController(
        repo,
        randomSeed: () => nextSeed++,
        clock: () => now,
      );
      addTearDown(listing.dispose);
      if (location != null)
        controller.setLocalLocation(location.$1, location.$2);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: PartnersScreen(
                controller: controller,
                directoryController: listing,
                mapTiles: _tiles(),
                activeTab: activeTab,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return controller;
    }

    testWidgets('the featured chip shows gold, then silver, then bronze', (
      tester,
    ) async {
      await pump(
        tester,
        _Directory([
          DirectoryPage([
            _store('g', tier: PartnerTier.gold),
            _store('s', tier: PartnerTier.silver),
            _store('b', tier: PartnerTier.bronze),
            _store('r'),
          ], total: 4),
        ]),
      );
      expect(find.text('متجر r'), findsOneWidget);
      // Gold, silver and bronze have their metal card, with the tier's name on
      // its tab; regular has neither.
      for (final tier in ['gold', 'silver', 'bronze']) {
        expect(
          find.byKey(ValueKey('partner-tier-card-$tier')),
          findsOneWidget,
        );
      }
      for (final name in ['ذهبي', 'فضي', 'برونزي']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('partner-card-r')),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is PartnerTierCardPainter,
          ),
        ),
        findsNothing,
      );
      expect(find.textContaining('عملياتك'), findsNothing);
      expect(find.textContaining('اكتشف شركاء'), findsNothing);

      await tester.tap(find.text('مميزون'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('متجر r'), findsNothing);
      final names = tester
          .widgetList<Text>(find.textContaining('متجر '))
          .map((text) => text.data)
          .toList();
      expect(names, ['متجر g', 'متجر s', 'متجر b']);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'the search shows what the server matched, then the list again',
      (tester) async {
        final repo = _Directory(
          [
            DirectoryPage([_store('a'), _store('b'), _store('c')], total: 3),
          ],
          // "غسالة" is a product of store b only: nothing on the card says so.
          searches: {
            'غسالة': [_store('b')],
          },
        );
        await pump(tester, repo);
        expect(find.text('متجر a'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('partners-search')),
          'غسالة',
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(repo.searched, isEmpty, reason: 'waits for the typing to pause');
        await tester.pump(PartnersScreen.searchPause);
        await tester.pump();
        expect(repo.searched, ['غسالة']);
        expect(find.text('متجر b'), findsOneWidget);
        expect(find.text('متجر a'), findsNothing);
        expect(find.text('متجر c'), findsNothing);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pump();
        expect(find.text('متجر a'), findsOneWidget);
        expect(find.text('متجر c'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a failed search offers to try again', (tester) async {
      final repo = _Directory([
        DirectoryPage([_store('a')], total: 1),
      ], searchFails: true);
      await pump(tester, repo);
      await tester.enterText(find.byKey(const Key('partners-search')), 'غسالة');
      await tester.pump(PartnersScreen.searchPause);
      await tester.pump();
      expect(find.byKey(const Key('partners-search-failed')), findsOneWidget);
      expect(find.text('متجر a'), findsNothing);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pump();
      expect(repo.searched, ['غسالة', 'غسالة']);
    });

    testWidgets('a rated partner shows its average and count under the name', (
      tester,
    ) async {
      await pump(
        tester,
        _Directory([
          DirectoryPage([
            _store('a', partnerId: 'p-a', average: 4.26, ratings: 27),
            _store('b', partnerId: 'p-b'),
          ], total: 2),
        ]),
      );
      final card = find.byKey(const ValueKey<String>('partner-card-a'));
      final badge = find.descendant(
        of: card,
        matching: find.byType(PartnerRatingBadge),
      );
      expect(
        find.descendant(of: badge, matching: find.text('4.3')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: badge, matching: find.text('(27)')),
        findsOneWidget,
      );
      // Under the name, so below the picture and not on it.
      final name = tester.getRect(
        find.descendant(of: card, matching: find.text('متجر a')),
      );
      expect(tester.getRect(badge).top, greaterThanOrEqualTo(name.bottom));
      // Nobody rated the other partner: its line is kept, empty, so both
      // cards have one height.
      final other = find.byKey(const ValueKey<String>('partner-card-b'));
      expect(
        find.descendant(
          of: other,
          matching: find.byKey(const Key('partner-rating-line')),
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(tester.getSize(other).height, tester.getSize(card).height);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a grid without ratings keeps the card as it was', (
      tester,
    ) async {
      await pump(
        tester,
        _Directory([
          DirectoryPage([_store('a'), _store('b')], total: 2),
        ]),
      );
      expect(find.byKey(const Key('partner-rating-line')), findsNothing);
      final unrated = tester.getSize(
        find.byKey(const ValueKey<String>('partner-card-a')),
      );

      // A new page, not the first one rebuilt.
      await tester.pumpWidget(const SizedBox());
      await pump(
        tester,
        _Directory([
          DirectoryPage([
            _store('a', partnerId: 'p-a', average: 5, ratings: 1),
            _store('b'),
          ], total: 2),
        ]),
      );
      final rated = tester.getSize(
        find.byKey(const ValueKey<String>('partner-card-a')),
      );
      expect(rated.height, greaterThan(unrated.height));
      expect(rated.height - unrated.height, lessThan(24));
    });

    for (final (width, scale) in const [
      (338.0, 1.0),
      (390.0, 1.3),
      (338.0, 1.3),
    ]) {
      for (final rated in const [true, false]) {
        testWidgets('the card does not overflow at $width px, text scale '
            '$scale, ${rated ? 'with' : 'without'} a rating', (tester) async {
          const long = 'مطعم الشام الكبير للمأكولات الشرقية والغربية والحلويات';
          await pump(
            tester,
            _Directory([
              DirectoryPage([
                DirectoryStore(
                  id: 'a',
                  name: long,
                  category: 'الطعام',
                  discountPercent: 12.5,
                  tier: PartnerTier.bronze,
                  partnerId: 'p-a',
                  ratingAverage: rated ? 4.26 : null,
                  ratingCount: rated ? 12345 : 0,
                ),
                _store('b', tier: PartnerTier.gold),
              ], total: 2),
            ]),
            width: width,
            textScale: scale,
          );
          final card = find.byKey(const ValueKey<String>('partner-card-a'));
          expect(card, findsOneWidget);
          // No overflow error, and everything stays inside the card.
          expect(tester.takeException(), isNull);
          final box = tester.getRect(card);
          final name = find.descendant(of: card, matching: find.text(long));
          expect(tester.widget<Text>(name).overflow, TextOverflow.ellipsis);
          expect(box.contains(tester.getRect(name).bottomLeft), isTrue);
          final badge = find.descendant(
            of: card,
            matching: find.byType(PartnerRatingBadge),
          );
          if (rated) {
            final rect = tester.getRect(badge);
            expect(rect.width, greaterThan(0));
            expect(rect.left, greaterThanOrEqualTo(box.left));
            expect(rect.right, lessThanOrEqualTo(box.right));
            expect(rect.top, greaterThanOrEqualTo(tester.getRect(name).bottom));
            expect(
              find.descendant(of: badge, matching: find.text('(12345)')),
              findsOneWidget,
            );
          } else {
            expect(badge, findsNothing);
          }
        });
      }
    }

    Finder heartButton() => find.byKey(const Key('partners-favourites'));

    /// Whether the heart beside the search box is on (filled).
    bool heartOn(WidgetTester tester) =>
        tester
            .widget<Icon>(
              find.descendant(of: heartButton(), matching: find.byType(Icon)),
            )
            .icon ==
        Icons.favorite_rounded;

    Future<void> tapHeart(WidgetTester tester) async {
      await tester.tap(heartButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    List<String?> shownNames(WidgetTester tester) => tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(JovxPartnerCard),
            matching: find.textContaining('متجر '),
          ),
        )
        .map((text) => text.data)
        .toList();

    testWidgets('the category chips come from the server, with their counts', (
      tester,
    ) async {
      final repo = _Directory(
        [
          DirectoryPage([
            _store('a', category: 'الطعام'),
            _store('b', category: 'الصحة'),
            _store('c', category: 'الطعام'),
          ], total: 3),
        ],
        categoryList: const [
          StoreCategory(id: 'الطعام', name: 'مطاعم', storeCount: 2),
          StoreCategory(id: 'الصحة', name: 'صيدليات', storeCount: 1),
        ],
      );
      await pump(tester, repo);
      expect(find.byKey(const Key('partners-chip-all')), findsOneWidget);
      // No partner has a tier: no "featured" chip.
      expect(find.byKey(const Key('partners-chip-featured')), findsNothing);
      final food = find.byKey(const ValueKey('partners-chip-الطعام'));
      expect(
        find.descendant(of: food, matching: find.text('مطاعم')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: food, matching: find.text('2')),
        findsOneWidget,
      );
      expect(find.text('3 شركاء'), findsOneWidget);

      await tester.tap(food);
      await tester.pump();
      expect(repo.applied.last.$1.categoryId, 'الطعام');
      expect(shownNames(tester), ['متجر a', 'متجر c']);
      expect(find.text('شريكان'), findsOneWidget);

      await tester.tap(find.byKey(const Key('partners-chip-all')));
      await tester.pump();
      expect(shownNames(tester), ['متجر a', 'متجر b', 'متجر c']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the order is chosen from the results line', (tester) async {
      final repo = _Directory([
        DirectoryPage([
          _store('a', discount: 5),
          _store('b', discount: 30),
          _store('c', discount: 15),
        ], total: 3),
      ]);
      await pump(tester, repo);
      expect(
        find.descendant(
          of: find.byKey(const Key('partners-sort')),
          matching: find.text('الكل'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('partners-sort')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('partners-sort-discount')));
      await tester.pumpAndSettle();
      expect(repo.applied.last.$1.sort, DirectorySort.discount);
      expect(shownNames(tester), ['متجر b', 'متجر c', 'متجر a']);
      expect(
        find.descendant(
          of: find.byKey(const Key('partners-sort')),
          matching: find.text('الأعلى خصم'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'a nearest request from Home sorts by distance, with each one',
      (tester) async {
        addTearDown(() => PartnersScreen.showNearestRequest.value = false);
        final repo = _Directory([
          DirectoryPage([
            _store('far', distance: 9000, tier: PartnerTier.gold),
            _store('none'),
            _store('near', distance: 1200),
          ], total: 3),
        ]);
        await pump(tester, repo, location: (33.5, 36.3));
        expect(shownNames(tester), ['متجر far', 'متجر none', 'متجر near']);

        PartnersScreen.showNearestRequest.value = true;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final (filters, latitude, _) = repo.applied.last;
        expect(filters, const DirectoryFilters(sort: DirectorySort.nearest));
        expect(latitude, 33.5);
        // Stores without coordinates last, as the server orders them.
        expect(shownNames(tester), ['متجر near', 'متجر far', 'متجر none']);
        // A regular card has the distance in a capsule, a tier card on the
        // line under the name.
        expect(find.text('يبعد 1.2 كم'), findsOneWidget);
        expect(find.textContaining('9.0 كم'), findsOneWidget);
        expect(find.text('يبعد 9.0 كم'), findsNothing);
        expect(
          find.byKey(const Key('partner-card-distance')),
          findsNWidgets(2),
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('partners-sort')),
            matching: find.text('الأقرب'),
          ),
          findsOneWidget,
        );
        expect(PartnersScreen.showNearestRequest.value, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    group('home requests, reset and tier sections', () {
      const gold = PartnerTier.gold;

      DirectoryStore food(
        String id, {
        PartnerTier? tier,
        double discount = 10,
      }) => _store(id, tier: tier, category: 'الطعام', discount: discount);

      /// Gold g1..g3 (odd), silver s1, regular r1, r2 (health, food).
      _Directory sections({Map<String, List<DirectoryStore>>? searches}) =>
          _Directory(
            [
              DirectoryPage([
                food('g1', tier: gold, discount: 30),
                food('g2', tier: gold, discount: 20),
                food('g3', tier: gold, discount: 5),
                food('s1', tier: PartnerTier.silver, discount: 15),
                _store('r1', category: 'الصحة', discount: 40),
                food('r2', discount: 1),
              ], total: 6),
            ],
            categoryList: const [
              StoreCategory(id: 'الطعام', name: 'مطاعم', storeCount: 5),
              StoreCategory(id: 'الصحة', name: 'صيدليات', storeCount: 1),
            ],
            searches: searches ?? const {},
          );

      Finder card(String id) =>
          find.byKey(ValueKey<String>('partner-card-$id'));
      Finder heading(String tier) =>
          find.byKey(ValueKey('partners-tier-$tier'));

      Finder sortLabelOf(String label) => find.descendant(
        of: find.byKey(const Key('partners-sort')),
        matching: find.text(label),
      );

      PartnersChip selectedChip(WidgetTester tester) => tester
          .widget<PartnersCategoryRail>(find.byType(PartnersCategoryRail))
          .selected;

      double scrollOffset(WidgetTester tester) => tester
          .widget<CustomScrollView>(find.byType(CustomScrollView))
          .controller!
          .offset;

      String searchText(WidgetTester tester) => tester
          .widget<TextField>(find.byKey(const Key('partners-search')))
          .controller!
          .text;

      Future<void> settle(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> chooseSort(WidgetTester tester, DirectorySort sort) async {
        await tester.tap(find.byKey(const Key('partners-sort')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('partners-sort-${sort.name}')));
        await tester.pumpAndSettle();
      }

      Future<void> search(WidgetTester tester, String text) async {
        await tester.enterText(find.byKey(const Key('partners-search')), text);
        await tester.pump(PartnersScreen.searchPause);
        await tester.pump();
      }

      NavigatorState navigator(WidgetTester tester) =>
          tester.state<NavigatorState>(find.byType(Navigator).first);

      Future<void> openAndCloseAnotherPage(WidgetTester tester) async {
        unawaited(
          navigator(tester).push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('صفحة الشريك')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('صفحة الشريك'), findsOneWidget);
        navigator(tester).pop();
        await tester.pumpAndSettle();
        expect(find.text('صفحة الشريك'), findsNothing);
      }

      /// The page in a state far from the original one: the food chip, the
      /// discount order and a search text.
      Future<_Directory> narrowed(
        WidgetTester tester,
        ValueNotifier<int> tab, {
        bool signedIn = false,
      }) async {
        final repo = sections(
          searches: {
            'برغر': [food('r2'), food('g1', tier: gold)],
          },
        );
        await pump(tester, repo, activeTab: tab, signedIn: signedIn);
        await tester.tap(find.byKey(const ValueKey('partners-chip-الطعام')));
        await settle(tester);
        await chooseSort(tester, DirectorySort.discount);
        await search(tester, 'برغر');
        expect(repo.applied.last.$1.categoryId, 'الطعام');
        expect(repo.applied.last.$1.sort, DirectorySort.discount);
        expect(repo.applied.last.$1.text, 'برغر');
        return repo;
      }

      void expectOriginalState(WidgetTester tester, _Directory repo) {
        expect(selectedChip(tester), const AllPartnersChip());
        expect(sortLabelOf('الكل'), findsOneWidget);
        expect(searchText(tester), isEmpty);
        expect(scrollOffset(tester), 0);
        // The whole list, in the server's order, with every section open.
        expect(
          shownNames(tester),
          ['g1', 'g2', 'g3', 's1', 'r1', 'r2'].map((id) => 'متجر $id'),
        );
      }

      // D1.
      testWidgets(
        'Home\'s "view all" of the featured partners opens «مميزون» with the '
        'default order and no search',
        (tester) async {
          addTearDown(() => PartnersScreen.showFeaturedRequest.value = false);
          final tab = ValueNotifier<int>(1);
          addTearDown(tab.dispose);
          final repo = await narrowed(tester, tab);

          PartnersScreen.showFeaturedRequest.value = true;
          await settle(tester);

          expect(PartnersScreen.showFeaturedRequest.value, isFalse);
          expect(
            repo.applied.last.$1,
            const DirectoryFilters(tier: DirectoryTierFilter.featured),
          );
          expect(selectedChip(tester), const FeaturedPartnersChip());
          expect(sortLabelOf('الكل'), findsOneWidget);
          expect(searchText(tester), isEmpty);
          expect(shownNames(tester), [
            'متجر g1',
            'متجر g2',
            'متجر g3',
            'متجر s1',
          ]);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('Home\'s request also turns favorites-only off', (
        tester,
      ) async {
        addTearDown(() => PartnersScreen.showFeaturedRequest.value = false);
        await pump(tester, sections(), signedIn: true);
        await tapHeart(tester);
        expect(heartOn(tester), isTrue);
        expect(find.text('المفضلة فاضية حالياً'), findsOneWidget);

        PartnersScreen.showFeaturedRequest.value = true;
        await settle(tester);
        expect(heartOn(tester), isFalse);
        expect(find.text('المفضلة فاضية حالياً'), findsNothing);
        expect(shownNames(tester), hasLength(4));
      });

      // D2.1.
      testWidgets('leaving the Partners tab and coming back finds the original '
          'state', (tester) async {
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = await narrowed(tester, tab, signedIn: true);
        // A favorites switch too, and a scrolled page.
        await tapHeart(tester);
        expect(heartOn(tester), isTrue);
        final before = repo.applied.length;

        tab.value = 2; // Store tab.
        await tester.pump();
        tab.value = 1;
        await settle(tester);

        expectOriginalState(tester, repo);
        expect(heartOn(tester), isFalse);
        // The default filters need no request: the whole list is in memory.
        expect(repo.applied, hasLength(before));
        expect(repo.asked, hasLength(1));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the page goes back to the top when it resets', (
        tester,
      ) async {
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = _Directory([
          DirectoryPage([
            for (var i = 0; i < 24; i++)
              _store('p${i.toString().padLeft(2, '0')}'),
          ], total: 24),
        ]);
        await pump(tester, repo, activeTab: tab);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
        await tester.pump();
        expect(scrollOffset(tester), greaterThan(300));

        tab.value = 0;
        await tester.pump();
        tab.value = 1;
        await settle(tester);
        expect(scrollOffset(tester), 0);
        expect(find.text('متجر p00'), findsOneWidget);
      });

      testWidgets('another tab changing does nothing while Partners stays '
          'shown', (tester) async {
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = await narrowed(tester, tab);
        tab.value = 1; // Same tab: no change event.
        await settle(tester);
        expect(repo.applied.last.$1.text, 'برغر');
        expect(selectedChip(tester), const CategoryPartnersChip('الطعام'));
      });

      testWidgets('a Home request made while the page is parked, then the tab '
          'switch, ends in the requested state', (tester) async {
        addTearDown(() => PartnersScreen.showFeaturedRequest.value = false);
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = await narrowed(tester, tab);
        tab.value = 0; // The member goes Home: the page resets.
        await settle(tester);
        final before = repo.applied.length;

        // What Home does: the request first, then the tab.
        PartnersScreen.showFeaturedRequest.value = true;
        tab.value = 1;
        await settle(tester);

        expect(selectedChip(tester), const FeaturedPartnersChip());
        expect(sortLabelOf('الكل'), findsOneWidget);
        expect(shownNames(tester), [
          'متجر g1',
          'متجر g2',
          'متجر g3',
          'متجر s1',
        ]);
        // One request for the featured list, none for anything else.
        expect(repo.applied.skip(before).map((a) => a.$1), [
          const DirectoryFilters(tier: DirectoryTierFilter.featured),
        ]);
        expect(PartnersScreen.showFeaturedRequest.value, isFalse);
      });

      testWidgets('the tab switch first and the Home request right after also '
          'end in the requested state', (tester) async {
        addTearDown(() => PartnersScreen.showNearestRequest.value = false);
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = _Directory([
          DirectoryPage([
            _store('far', distance: 9000, tier: gold),
            _store('none'),
            _store('near', distance: 1200),
          ], total: 3),
        ]);
        await pump(tester, repo, activeTab: tab, location: (33.5, 36.3));
        tab.value = 2;
        await tester.pump();
        final before = repo.applied.length;

        tab.value = 1;
        PartnersScreen.showNearestRequest.value = true;
        await settle(tester);

        expect(repo.applied.skip(before).map((a) => a.$1), [
          const DirectoryFilters(sort: DirectorySort.nearest),
        ]);
        expect(shownNames(tester), ['متجر near', 'متجر far', 'متجر none']);
        expect(sortLabelOf('الأقرب'), findsOneWidget);
      });

      testWidgets('a request made before the page was built is kept, and the '
          'later reset does not repeat it', (tester) async {
        addTearDown(() => PartnersScreen.showFeaturedRequest.value = false);
        PartnersScreen.showFeaturedRequest.value = true;
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = sections();
        await pump(tester, repo, activeTab: tab);
        expect(selectedChip(tester), const FeaturedPartnersChip());
        // Asked once by the request, and again when the list came (the
        // controller repeats filters chosen before it): the same filters.
        expect(repo.applied.map((a) => a.$1).toSet(), {
          const DirectoryFilters(tier: DirectoryTierFilter.featured),
        });
        expect(PartnersScreen.showFeaturedRequest.value, isFalse);
      });

      // D2.2.
      testWidgets('«الكل» clears the chip and the sort, and leaves the search '
          'alone', (tester) async {
        final repo = sections(
          searches: {
            'برغر': [food('r2'), food('g1', tier: gold)],
          },
        );
        await pump(tester, repo, location: (33.5, 36.3));
        await chooseSort(tester, DirectorySort.nearest);
        await tester.tap(find.byKey(const ValueKey('partners-chip-الطعام')));
        await settle(tester);
        // A category keeps the order, as before.
        expect(repo.applied.last.$1.sort, DirectorySort.nearest);
        await search(tester, 'برغر');
        expect(repo.applied.last.$1.sort, DirectorySort.nearest);

        await tester.tap(find.byKey(const Key('partners-chip-all')));
        await settle(tester);
        expect(
          repo.applied.last.$1,
          const DirectoryFilters(text: 'برغر', sort: DirectorySort.recommended),
        );
        expect(searchText(tester), 'برغر');
        expect(sortLabelOf('الكل'), findsOneWidget);
        expect(selectedChip(tester), const AllPartnersChip());
      });

      testWidgets(
        '«الكل» after Home\'s nearby partners shows the default order '
        'again',
        (tester) async {
          addTearDown(() => PartnersScreen.showNearestRequest.value = false);
          final repo = _Directory([
            DirectoryPage([
              _store('far', distance: 9000, tier: gold),
              _store('none'),
              _store('near', distance: 1200),
            ], total: 3),
          ]);
          await pump(tester, repo, location: (33.5, 36.3));
          PartnersScreen.showNearestRequest.value = true;
          await settle(tester);
          expect(shownNames(tester), ['متجر near', 'متجر far', 'متجر none']);
          final before = repo.applied.length;

          await tester.tap(find.byKey(const Key('partners-chip-all')));
          await settle(tester);
          expect(shownNames(tester), ['متجر far', 'متجر none', 'متجر near']);
          expect(sortLabelOf('الكل'), findsOneWidget);
          // Back at the default filters: nothing to ask the server.
          expect(repo.applied, hasLength(before));
        },
      );

      testWidgets('a category chip and «مميزون» keep the chosen order', (
        tester,
      ) async {
        final repo = sections();
        await pump(tester, repo);
        await chooseSort(tester, DirectorySort.discount);
        await tester.tap(find.byKey(const Key('partners-chip-featured')));
        await settle(tester);
        expect(repo.applied.last.$1.sort, DirectorySort.discount);
        expect(repo.applied.last.$1.tier, DirectoryTierFilter.featured);
        await tester.tap(find.byKey(const ValueKey('partners-chip-الطعام')));
        await settle(tester);
        expect(repo.applied.last.$1.sort, DirectorySort.discount);
        expect(repo.applied.last.$1.categoryId, 'الطعام');
      });

      // D2.3.
      testWidgets('opening a page over this one and coming back changes '
          'nothing', (tester) async {
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = await narrowed(tester, tab);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -80));
        await tester.pump();
        final offset = scrollOffset(tester);
        final asked = repo.asked.length;
        final applied = repo.applied.length;
        final names = shownNames(tester);

        await openAndCloseAnotherPage(tester);

        expect(repo.asked, hasLength(asked));
        expect(repo.applied, hasLength(applied));
        expect(selectedChip(tester), const CategoryPartnersChip('الطعام'));
        expect(sortLabelOf('الأعلى خصم'), findsOneWidget);
        expect(searchText(tester), 'برغر');
        expect(shownNames(tester), names);
        expect(scrollOffset(tester), offset);
      });

      // D3.
      testWidgets('the sort sheet lists «الكل», «الأقرب», «الأعلى خصم» and '
          'nothing else', (tester) async {
        expect(DirectorySort.values, [
          DirectorySort.recommended,
          DirectorySort.nearest,
          DirectorySort.discount,
        ]);
        await pump(tester, sections());
        await tester.tap(find.byKey(const Key('partners-sort')));
        await tester.pumpAndSettle();
        final tiles = tester.widgetList<ListTile>(find.byType(ListTile));
        expect(tiles.map((tile) => (tile.title! as Text).data), [
          'الكل',
          'الأقرب',
          'الأعلى خصم',
        ]);
        expect(find.text('الاسم'), findsNothing);
        expect(find.text('الأنسب'), findsNothing);
      });

      /// The food partners, in the server's default order: gold g1..g3,
      /// silver s1, regular r2 (one list with a heading per tier).
      Future<void> toTiered(WidgetTester tester) async {
        await tester.tap(find.byKey(const ValueKey('partners-chip-الطعام')));
        await settle(tester);
      }

      // D4.
      testWidgets('a tier heading folds and opens only its own cards', (
        tester,
      ) async {
        await pump(tester, sections());
        await toTiered(tester);
        for (final id in ['g1', 'g2', 'g3', 's1', 'r2']) {
          expect(card(id), findsOneWidget);
        }
        final grids = find.byType(SliverGrid).evaluate().length;

        await tester.tap(heading('gold'));
        await tester.pumpAndSettle();
        for (final id in ['g1', 'g2', 'g3']) {
          expect(card(id), findsNothing);
        }
        for (final id in ['s1', 'r2']) {
          expect(card(id), findsOneWidget);
        }
        // No grid is kept for the folded section.
        expect(find.byType(SliverGrid), findsNWidgets(grids - 1));
        expect(heading('gold'), findsOneWidget);

        await tester.tap(heading('gold'));
        await tester.pumpAndSettle();
        for (final id in ['g1', 'g2', 'g3', 's1', 'r2']) {
          expect(card(id), findsOneWidget);
        }
        expect(find.byType(SliverGrid), findsNWidgets(grids));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the heading is a 48 high button with an arrow turning '
          'half a round, in right-to-left', (tester) async {
        final semantics = tester.ensureSemantics();
        await pump(tester, sections());
        await toTiered(tester);
        final goldHeading = heading('gold');
        expect(tester.getSize(goldHeading).height, greaterThanOrEqualTo(48));
        expect(
          Directionality.of(tester.element(goldHeading)),
          TextDirection.rtl,
        );

        AnimatedRotation arrowOf(Finder h) => tester.widget<AnimatedRotation>(
          find.descendant(
            of: h,
            matching: find.byKey(const Key('partners-tier-arrow')),
          ),
        );
        final icon = tester.widget<Icon>(
          find.descendant(
            of: find.descendant(
              of: goldHeading,
              matching: find.byKey(const Key('partners-tier-arrow')),
            ),
            matching: find.byType(Icon),
          ),
        );
        // The chevron the app's expandable tiles use; vertical, so no mirror.
        expect(icon.icon, Icons.expand_more_rounded);
        expect(arrowOf(goldHeading).turns, 0.5);
        // Right to left: the arrow is at the left end, the title right of it.
        expect(
          tester
              .getCenter(find.byKey(const Key('partners-tier-arrow')).first)
              .dx,
          lessThan(tester.getCenter(find.text('الشركاء الذهبيون')).dx),
        );

        var data = tester.getSemantics(goldHeading);
        expect(data.label, 'الشركاء الذهبيون');
        expect(data.value, 'مفتوح');
        expect(data.hint, 'اضغط لطي القسم');
        expect(data.flagsCollection.isExpanded, ui.Tristate.isTrue);
        expect(data.flagsCollection.isButton, isTrue);

        await tester.tap(goldHeading);
        await tester.pumpAndSettle();
        expect(arrowOf(goldHeading).turns, 0);
        // The other arrows did not move.
        expect(arrowOf(heading('silver')).turns, 0.5);
        data = tester.getSemantics(goldHeading);
        expect(data.value, 'مطوي');
        expect(data.hint, 'اضغط لفتح القسم');
        expect(data.flagsCollection.isExpanded, ui.Tristate.isFalse);
        semantics.dispose();
      });

      testWidgets('the heading works with the keyboard', (tester) async {
        await pump(tester, sections());
        await toTiered(tester);
        final inner = find.descendant(
          of: heading('silver'),
          matching: find.text('الشركاء الفضيون'),
        );
        Focus.of(tester.element(inner)).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(card('s1'), findsNothing);
        expect(card('g1'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(card('s1'), findsOneWidget);
      });

      testWidgets('an odd section keeps its last card centered, section by '
          'section', (tester) async {
        await pump(tester, sections());
        await toTiered(tester);
        final centre = tester.getSize(find.byType(CustomScrollView)).width / 2;
        // Gold has three cards: the third sits alone in the middle. Silver
        // and the others have their own rows, one card each.
        expect(tester.getCenter(card('g3')).dx, closeTo(centre, 1));
        expect(tester.getCenter(card('s1')).dx, closeTo(centre, 1));
        expect(tester.getCenter(card('r2')).dx, closeTo(centre, 1));
        expect(tester.getCenter(card('g1')).dx, isNot(closeTo(centre, 20)));

        await tester.tap(heading('silver'));
        await tester.pumpAndSettle();
        expect(tester.getCenter(card('g3')).dx, closeTo(centre, 1));
        expect(card('s1'), findsNothing);
      });

      testWidgets('a folded section stays folded after opening another page '
          'and coming back', (tester) async {
        await pump(tester, sections());
        await toTiered(tester);
        await tester.tap(heading('gold'));
        await tester.pumpAndSettle();
        expect(card('g1'), findsNothing);

        await openAndCloseAnotherPage(tester);
        expect(card('g1'), findsNothing);
        expect(card('s1'), findsOneWidget);
      });

      testWidgets('folded sections are forgotten when the chip changes and '
          'when the page resets', (tester) async {
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        await pump(tester, sections(), activeTab: tab);
        await toTiered(tester);
        await tester.tap(heading('gold'));
        await tester.pumpAndSettle();
        expect(card('g1'), findsNothing);

        // Another chip, then back: the sections start open again.
        await tester.tap(find.byKey(const Key('partners-chip-featured')));
        await settle(tester);
        expect(card('g1'), findsOneWidget);
        await tester.tap(heading('gold'));
        await tester.pumpAndSettle();
        expect(card('g1'), findsNothing);
        await tester.tap(find.byKey(const ValueKey('partners-chip-الطعام')));
        await settle(tester);
        expect(card('g1'), findsOneWidget);

        // Tapping the chip already on does not forget them.
        await tester.tap(heading('silver'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('partners-chip-الطعام')));
        await settle(tester);
        expect(card('s1'), findsNothing);

        // The reset forgets them.
        tab.value = 2;
        await tester.pump();
        tab.value = 1;
        await settle(tester);
        expect(card('s1'), findsOneWidget);
      });
    });

    group('heart, random order, refresh and pages', () {
      List<DirectoryStore> many(int count, {String prefix = 's'}) => [
        for (var i = 0; i < count; i++)
          _store('$prefix${i.toString().padLeft(2, '0')}', partnerId: 'p$i'),
      ];

      _Directory forty5({Map<String, List<DirectoryStore>>? searches}) =>
          _Directory([
            DirectoryPage(many(45), total: 45),
          ], searches: searches ?? const {});

      Finder cardOf(String id) =>
          find.byKey(ValueKey<String>('partner-card-$id'));

      int cardCount() => find.byType(JovxPartnerCard).evaluate().length;

      Future<void> settle(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> scrollToEnd(WidgetTester tester) async {
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -6000),
        );
        await settle(tester);
      }

      Future<void> toTop(WidgetTester tester) async {
        tester
            .widget<CustomScrollView>(find.byType(CustomScrollView))
            .controller!
            .jumpTo(0);
        await tester.pump();
      }

      /// Scrolls to the end until nothing more is asked (a fling carries on
      /// into the page that has just arrived).
      Future<void> loadEverything(WidgetTester tester) async {
        for (var i = 0; i < 6 && !listing.fullyLoaded; i++) {
          await scrollToEnd(tester);
        }
        expect(listing.fullyLoaded, isTrue);
      }

      Future<void> chip(WidgetTester tester, String key) async {
        await tester.tap(find.byKey(ValueKey(key)));
        await settle(tester);
      }

      Text countLine(WidgetTester tester) =>
          tester.widget<Text>(find.byKey(const Key('partners-count')));

      // O1.
      testWidgets('the filter button and its sheet are gone; a heart sits '
          'beside the search box instead', (tester) async {
        await pump(tester, forty5(), signedIn: true);
        expect(find.byKey(const Key('partners-filter')), findsNothing);
        expect(find.byIcon(Icons.tune_rounded), findsNothing);
        expect(heartButton(), findsOneWidget);
        final box = tester.getRect(find.byKey(const Key('partners-search')));
        final heart = tester.getRect(heartButton());
        // Right to left: the buttons come after the box, at its left.
        expect(heart.right, lessThanOrEqualTo(box.left));
        expect(heart.size, const Size.square(48));
        expect(heartOn(tester), isFalse);
      });

      testWidgets('the heart narrows the list to the favorites through the '
          'filters, and back', (tester) async {
        final repo = forty5();
        await pump(tester, repo, signedIn: true);
        await tapHeart(tester);
        expect(heartOn(tester), isTrue);
        expect(listing.filters, const DirectoryFilters(favouritesOnly: true));
        expect(repo.applied.last.$1.favouritesOnly, isTrue);
        // No tier, no "open now": the server is never asked for them.
        expect(repo.applied.last.$1.tier, DirectoryTierFilter.any);

        await tapHeart(tester);
        expect(heartOn(tester), isFalse);
        expect(listing.filters, const DirectoryFilters());
      });

      testWidgets('the heart keeps the search text and the chip', (
        tester,
      ) async {
        final repo = _Directory(
          [DirectoryPage(many(5), total: 5)],
          categoryList: const [StoreCategory(id: 'الطعام', name: 'مطاعم')],
          favouritePartners: {'p0'},
        );
        await pump(tester, repo, signedIn: true);
        await chip(tester, 'partners-chip-الطعام');
        await tapHeart(tester);
        expect(
          listing.filters,
          const DirectoryFilters(categoryId: 'الطعام', favouritesOnly: true),
        );
        expect(shownNames(tester), ['متجر s00']);
      });

      // O2.
      testWidgets('«الكل» asks for the random order, with a seed, and shows no '
          'tier headings', (tester) async {
        nextSeed = 1;
        final repo = _Directory([
          DirectoryPage([
            _store('g', tier: PartnerTier.gold),
            _store('s', tier: PartnerTier.silver),
            _store('r1'),
            _store('r2'),
          ], total: 4),
        ]);
        await pump(tester, repo);
        expect(repo.pageCalls.single.seed, 1);
        expect(repo.pageCalls.single.filters, const DirectoryFilters());
        // The server's gold is not first here.
        expect(shownNames(tester), ['متجر s', 'متجر r1', 'متجر r2', 'متجر g']);
        expect(find.byKey(const ValueKey('partners-tier-gold')), findsNothing);
        expect(
          find.byKey(const ValueKey('partners-tier-silver')),
          findsNothing,
        );
        expect(find.byKey(const Key('partners-tier-toggle')), findsNothing);
      });

      testWidgets('a category, a search, the favorites and «مميزون» keep the '
          "server's default order, with headings when they are grouped", (
        tester,
      ) async {
        final repo = _Directory(
          [
            DirectoryPage([
              _store('g1', tier: PartnerTier.gold),
              _store('g2', tier: PartnerTier.gold),
              _store('s1', tier: PartnerTier.silver),
              _store('r1'),
            ], total: 4),
          ],
          searches: {
            'متجر': [
              _store('g1', tier: PartnerTier.gold),
              _store('s1', tier: PartnerTier.silver),
              _store('r1'),
            ],
          },
          categoryList: const [StoreCategory(id: 'الطعام', name: 'مطاعم')],
        );
        nextSeed = 1;
        await pump(tester, repo, signedIn: true);
        expect(find.byKey(const Key('partners-tier-toggle')), findsNothing);

        await chip(tester, 'partners-chip-الطعام');
        expect(repo.applied.last.$1.sort, DirectorySort.recommended);
        expect(repo.pageCalls.last.seed, isNull);
        expect(shownNames(tester), [
          'متجر g1',
          'متجر g2',
          'متجر s1',
          'متجر r1',
        ]);
        expect(
          find.byKey(const ValueKey('partners-tier-gold')),
          findsOneWidget,
        );

        await chip(tester, 'partners-chip-featured');
        expect(repo.pageCalls.last.seed, isNull);
        expect(shownNames(tester), ['متجر g1', 'متجر g2', 'متجر s1']);

        await chip(tester, 'partners-chip-all');
        await tapHeart(tester);
        expect(repo.pageCalls.last.seed, isNull);
        expect(repo.pageCalls.last.filters.favouritesOnly, isTrue);
      });

      testWidgets('the nearest and the discount orders never show headings, '
          'whatever the tiers', (tester) async {
        final repo = _Directory([
          DirectoryPage([
            _store('g', tier: PartnerTier.gold, distance: 900, discount: 5),
            _store('s', tier: PartnerTier.silver, distance: 100, discount: 50),
            _store('r', distance: 500, discount: 20),
            _store('r2', distance: 700, discount: 1),
          ], total: 4),
        ]);
        await pump(tester, repo, location: (33.5, 36.3));
        Future<void> choose(DirectorySort sort) async {
          await tester.tap(find.byKey(const Key('partners-sort')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(ValueKey('partners-sort-${sort.name}')));
          await tester.pumpAndSettle();
        }

        await choose(DirectorySort.nearest);
        expect(shownNames(tester), ['متجر s', 'متجر r', 'متجر r2', 'متجر g']);
        expect(find.byKey(const Key('partners-tier-toggle')), findsNothing);
        await choose(DirectorySort.discount);
        expect(shownNames(tester), ['متجر s', 'متجر r', 'متجر g', 'متجر r2']);
        expect(find.byKey(const Key('partners-tier-toggle')), findsNothing);
        expect(repo.pageCalls.last.seed, isNull);
      });

      testWidgets('the sort sheet shows a neutral icon for «الكل», not the '
          'sparkle', (tester) async {
        await pump(tester, forty5());
        await tester.tap(find.byKey(const Key('partners-sort')));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('partners-sort-recommended')),
            matching: find.byIcon(Icons.grid_view_rounded),
          ),
          findsOneWidget,
        );
      });

      // O3.
      testWidgets('a pull to refresh shows a new random order', (tester) async {
        final repo = _Directory([DirectoryPage(many(6), total: 6)]);
        await pump(tester, repo);
        expect(shownNames(tester).first, 'متجر s00');
        await tester.fling(
          find.byType(CustomScrollView),
          const Offset(0, 400),
          1000,
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(repo.pageCalls.map((c) => c.seed), [0, 1]);
        expect(shownNames(tester).first, 'متجر s01');
        expect(repo.probes, hasLength(2), reason: 'the featured count too');
      });

      testWidgets('the tab hidden for four seconds then shown asks nothing; '
          'hidden for six, it asks once, with a new seed', (tester) async {
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = forty5();
        await pump(tester, repo, activeTab: tab);
        expect(repo.pageCalls, hasLength(1));
        final first = shownNames(tester);

        tab.value = 2;
        await tester.pump();
        now = now.add(const Duration(seconds: 4));
        tab.value = 1;
        await settle(tester);
        expect(repo.pageCalls, hasLength(1));
        expect(shownNames(tester), first);

        tab.value = 2;
        await tester.pump();
        now = now.add(const Duration(seconds: 6));
        tab.value = 1;
        await settle(tester);
        expect(repo.pageCalls, hasLength(2));
        expect(repo.pageCalls.last.seed, 1);
        expect(repo.pageCalls.last.offset, 0);
        expect(shownNames(tester).first, 'متجر s01');
        expect(shownNames(tester), isNot(first));
      });

      testWidgets('a chip away and back: within five seconds the same results, '
          'after six a new seed', (tester) async {
        final repo = _Directory(
          [DirectoryPage(many(6), total: 6)],
          categoryList: const [StoreCategory(id: 'الطعام', name: 'مطاعم')],
        );
        await pump(tester, repo);
        await chip(tester, 'partners-chip-الطعام');
        now = now.add(const Duration(seconds: 4));
        final before = repo.pageCalls.length;
        await chip(tester, 'partners-chip-all');
        expect(repo.pageCalls.length, before);
        expect(shownNames(tester).first, 'متجر s00');

        await chip(tester, 'partners-chip-الطعام');
        now = now.add(const Duration(seconds: 6));
        await chip(tester, 'partners-chip-all');
        expect(repo.pageCalls.last.seed, 1);
        expect(shownNames(tester).first, 'متجر s01');
      });

      testWidgets('opening a partner\'s page and coming back, after ten '
          'minutes, asks nothing and changes nothing', (tester) async {
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = forty5();
        await pump(tester, repo, activeTab: tab);
        await scrollToEnd(tester);
        final calls = repo.calls.length;
        final names = shownNames(tester);
        final offset = tester
            .widget<CustomScrollView>(find.byType(CustomScrollView))
            .controller!
            .offset;

        unawaited(
          tester
              .state<NavigatorState>(find.byType(Navigator).first)
              .push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('صفحة الشريك')),
                ),
              ),
        );
        await tester.pumpAndSettle();
        now = now.add(const Duration(minutes: 10));
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        await settle(tester);

        expect(repo.calls.length, calls);
        expect(shownNames(tester), names);
        expect(
          tester
              .widget<CustomScrollView>(find.byType(CustomScrollView))
              .controller!
              .offset,
          offset,
        );
      });

      // O4.
      testWidgets('the first page is twenty stores; scrolling to the end '
          'asks for the next, once, with the same seed', (tester) async {
        nextSeed = 7;
        final repo = forty5()..pageHolds[20] = Completer<void>();
        await pump(tester, repo);
        expect(repo.pageCalls.map((c) => (c.offset, c.limit)), [(0, 20)]);
        expect(cardCount(), lessThan(20), reason: 'a lazy grid');
        expect(find.byKey(const Key('partners-more-loading')), findsNothing);

        await scrollToEnd(tester);
        expect(repo.pageCalls.map((c) => (c.offset, c.limit)), [
          (0, 20),
          (20, 20),
        ]);
        expect(find.byKey(const Key('partners-more-loading')), findsOneWidget);
        // More scrolling while it loads asks nothing.
        await scrollToEnd(tester);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
        await scrollToEnd(tester);
        expect(repo.pageCalls, hasLength(2));

        repo.pageHolds[20]!.complete();
        await settle(tester);
        expect(find.byKey(const Key('partners-more-loading')), findsNothing);
        expect(listing.shown, hasLength(40));
        await scrollToEnd(tester);
        expect(repo.pageCalls.map((c) => (c.offset, c.seed)), [
          (0, 7),
          (20, 7),
          (40, 7),
        ]);
        await scrollToEnd(tester);
        expect(listing.shown, hasLength(45));
        expect(repo.pageCalls, hasLength(3), reason: 'nothing after the total');
        expect(find.byKey(const Key('partners-more-loading')), findsNothing);
        expect(find.byKey(const Key('partners-more-failed')), findsNothing);
      });

      testWidgets('a page is asked for when the end is within 600 pixels, '
          'not before', (tester) async {
        final repo = forty5()..pageHolds[20] = Completer<void>();
        await pump(tester, repo);
        final scroll = tester
            .widget<CustomScrollView>(find.byType(CustomScrollView))
            .controller!;
        scroll.jumpTo(scroll.position.maxScrollExtent - 700);
        await settle(tester);
        expect(scroll.position.extentAfter, 700);
        expect(repo.pageCalls, hasLength(1));
        scroll.jumpTo(scroll.position.maxScrollExtent - 599);
        await settle(tester);
        expect(repo.pageCalls, hasLength(2));
        expect(repo.pageCalls.last.offset, 20);
      });

      testWidgets('a first page that does not fill the screen asks for the '
          'next at once, until it fills or ends', (tester) async {
        final repo = forty5();
        await pump(tester, repo, height: 9000);
        await settle(tester);
        await settle(tester);
        expect(repo.pageCalls.map((c) => c.offset), [0, 20, 40]);
        expect(listing.shown, hasLength(45));
      });

      testWidgets('a failed page shows a row with a retry that asks the same '
          'page again, and nothing asks by itself meanwhile', (tester) async {
        final repo = forty5()..failOffsets.add(20);
        await pump(tester, repo);
        await scrollToEnd(tester);
        expect(find.byKey(const Key('partners-more-failed')), findsOneWidget);
        expect(find.text('تعذر تحميل المزيد من الشركاء'), findsOneWidget);
        expect(find.byKey(const Key('partners-more-loading')), findsNothing);
        final asked = repo.pageCalls.length;
        // Scrolling about and waiting do not retry by themselves.
        await scrollToEnd(tester);
        await tester.pump(const Duration(seconds: 3));
        expect(repo.pageCalls.length, asked);

        await tester.tap(find.byKey(JovxErrorState.retryKey));
        await settle(tester);
        expect(repo.pageCalls.last.offset, 20);
        expect(repo.pageCalls.last.seed, repo.pageCalls.first.seed);
        expect(find.byKey(const Key('partners-more-failed')), findsNothing);
        expect(listing.shown, hasLength(40));
      });

      testWidgets('a store of a partner already shown, on the second page, '
          'joins that card and moves no card', (tester) async {
        // The partner of s00 has a second store, s30, on page two.
        final repo = forty5();
        final legacy = [
          _legacy('p-multi', 'متجر s00', branches: ['s00', 's30']),
        ];
        await pump(tester, repo, legacy: legacy);
        expect(cardOf('p-multi'), findsOneWidget);
        expect(listing.shown!.map((s) => s.id), isNot(contains('s30')));
        final tops = {
          for (final id in ['p-multi', 's01', 's02', 's03'])
            id: tester.getTopLeft(cardOf(id)),
        };

        await loadEverything(tester);
        await toTop(tester);
        expect(cardOf('p-multi'), findsOneWidget, reason: 'one card, not two');
        expect(cardOf('s30'), findsNothing);
        expect(find.text('متجر s00'), findsOneWidget);
        for (final entry in tops.entries) {
          final now = tester.getTopLeft(cardOf(entry.key));
          expect(
            (now - entry.value).distance,
            lessThan(1),
            reason: '${entry.key} stayed where it was',
          );
        }
        // 45 stores, two of them one card.
        final entries = directoryEntries(listing.shown!, legacy);
        expect(entries, hasLength(44));
        expect(entries.first.storeIds, ['s00', 's30']);
        expect(countLine(tester).data, '44 شريكاً');
      });

      group('the map', () {
        PartnersMapSheet sheet(WidgetTester tester) =>
            tester.widget<PartnersMapSheet>(find.byType(PartnersMapSheet));

        Future<void> openMap(WidgetTester tester) async {
          await tester.tap(find.byKey(const Key('partners-map')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          // The map fits its camera on its first frame.
          await tester.pump(const Duration(milliseconds: 100));
        }

        Finder pin(String id) => find.byKey(ValueKey('partners-map-pin-$id'));

        testWidgets('asks for every store of the filters, not only the pages '
            'loaded, in the default order with the same location', (
          tester,
        ) async {
          final repo = forty5();
          await pump(tester, repo, location: (33.5, 36.3));
          // Only the first page of 20 is on the page.
          expect(listing.shown, hasLength(20));
          await listing.apply(const DirectoryFilters(sort: DirectorySort.nearest));
          await settle(tester);
          final before = repo.calls.length;

          await openMap(tester);
          final asked = repo.calls.skip(before).toList();
          expect(asked, hasLength(1), reason: '45 stores fit one page of 50');
          expect(asked.single.offset, 0);
          expect(asked.single.limit, 50);
          expect(asked.single.filters.sort, DirectorySort.recommended);
          expect((asked.single.latitude, asked.single.longitude), (33.5, 36.3));
          expect(sheet(tester).map.stores, hasLength(45));
          // The page itself kept its own list.
          expect(listing.shown, hasLength(20));
          expect(listing.filters.sort, DirectorySort.nearest);
          // One pin per store (all at one place: one camera, all built).
          expect(find.byType(FlutterMap), findsOneWidget);
          expect(find.byIcon(Icons.location_on), findsNWidgets(45));
          expect(tester.takeException(), isNull);
        });

        testWidgets('keeps the search and category of the page', (tester) async {
          final repo = forty5(
            searches: {
              'شاورما': [_store('hit')],
            },
          );
          await pump(tester, repo);
          await listing.search('شاورما');
          await tester.pump(const Duration(milliseconds: 400));
          await settle(tester);
          final before = repo.calls.length;

          await openMap(tester);
          final asked = repo.calls.skip(before).toList();
          expect(asked.single.filters.text, 'شاورما');
          expect(sheet(tester).map.stores.map((s) => s.id), ['hit']);
        });

        testWidgets('pins sit on the Spring coordinates, not the old '
            'branch\'s, and a partner with two stores has two pins', (
          tester,
        ) async {
          final repo = _Directory([
            DirectoryPage([
              DirectoryStore(
                id: 's1',
                name: 'متجر s1',
                latitude: 33.5,
                longitude: 36.3,
              ),
              DirectoryStore(
                id: 's2',
                name: 'متجر s2',
                latitude: 33.5,
                longitude: 36.3,
              ),
            ], total: 2),
          ]);
          // The old catalog has both as branches of one partner, with pins in
          // another country, or none.
          final legacy = [
            PartnerSummary(
              id: 'p1',
              slug: 'p1',
              name: 'مطعم',
              category: 'الطعام',
              discount: 5,
              imageUrl: '',
              description: '',
              location: '',
              featured: false,
              branches: const [
                PartnerBranch(
                  id: 's1',
                  name: 'x',
                  city: '',
                  address: '',
                  latitude: 10,
                  longitude: 10,
                ),
                PartnerBranch(
                  id: 's2',
                  name: 'y',
                  city: '',
                  address: '',
                  latitude: null,
                  longitude: null,
                ),
              ],
            ),
          ];
          await pump(tester, repo, legacy: legacy);
          await openMap(tester);
          expect(pin('s1'), findsOneWidget);
          expect(pin('s2'), findsOneWidget);
          expect(find.byIcon(Icons.location_on), findsNWidgets(2));
        });

        testWidgets('«فتح الشريك» opens the partner with all its stores, also '
            'ones on a page not loaded', (tester) async {
          // 45 stores; the partner's two are far from each other and from
          // the rest, so their pins can be tapped.
          final far = {'s30': (35.0, 38.0), 's31': (31.0, 34.0)};
          final repo = _Directory([
            DirectoryPage([
              for (var i = 0; i < 45; i++)
                DirectoryStore(
                  id: 's$i',
                  name: 'متجر s$i',
                  latitude: far['s$i']?.$1 ?? 33.0,
                  longitude: far['s$i']?.$2 ?? 36.0,
                ),
            ], total: 45),
          ]);
          final legacy = [
            _legacy('p-multi', 'متجر s30', branches: ['s30', 's31']),
          ];
          await pump(tester, repo, legacy: legacy);
          expect(listing.shown!.map((s) => s.id), isNot(contains('s30')));
          await openMap(tester);

          await tester.tap(pin('s30'));
          await tester.pump();
          await tester.tap(find.byKey(const Key('partners-map-open')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          final page = tester.widget<PartnerDetailsScreen>(
            find.byType(PartnerDetailsScreen),
          );
          expect(page.partner.id, 'p-multi');
          expect(page.springStores!.map((s) => s.id), ['s30', 's31']);
        });

        testWidgets('a server without the directory shows the legacy '
            'partners\' branches that have a pin', (tester) async {
          final repo = _Directory(const [], unavailable: true);
          final legacy = [
            PartnerSummary(
              id: 'p1',
              slug: 'p1',
              name: 'مطعم',
              category: 'الطعام',
              discount: 5,
              imageUrl: '',
              description: '',
              location: '',
              featured: false,
              branches: const [
                PartnerBranch(
                  id: 'b1',
                  name: 'x',
                  city: 'دمشق',
                  address: 'المزة',
                  latitude: 33.5,
                  longitude: 36.3,
                ),
                PartnerBranch(
                  id: 'b2',
                  name: 'y',
                  city: '',
                  address: '',
                  latitude: null,
                  longitude: null,
                ),
              ],
            ),
          ];
          await pump(tester, repo, legacy: legacy);
          expect(listing.ready, isFalse);
          await openMap(tester);
          expect(pin('b1'), findsOneWidget);
          expect(pin('b2'), findsNothing);
          await tester.tap(pin('b1'));
          await tester.pump();
          expect(find.text('دمشق — المزة'), findsOneWidget);
        });

        testWidgets('a failing read shows the error, and retry asks again', (
          tester,
        ) async {
          final repo = forty5();
          await pump(tester, repo);
          repo.failOffsets.add(0);
          await openMap(tester);
          expect(find.byKey(const Key('partners-map-failed')), findsOneWidget);

          await tester.tap(find.byKey(const Key('jovx-error-retry')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.byKey(const Key('partners-map-failed')), findsNothing);
          expect(find.byType(FlutterMap), findsOneWidget);
        });
      });

      testWidgets('the number of partners shows only once the whole list is '
          'loaded', (tester) async {
        await pump(tester, forty5());
        expect(countLine(tester).data, isEmpty);
        await loadEverything(tester);
        await toTop(tester);
        expect(countLine(tester).data, '45 شريكاً');
      });

      testWidgets('the chip counts: «الكل» the total of the list, a category '
          'the server\'s count, «مميزون» the featured total; no chip without '
          'a featured partner', (tester) async {
        final repo = _Directory(
          [
            DirectoryPage([
              ...many(43),
              _store('g1', tier: PartnerTier.gold),
              _store('g2', tier: PartnerTier.silver),
            ], total: 45),
          ],
          categoryList: const [
            StoreCategory(id: 'الطعام', name: 'مطاعم', storeCount: 45),
          ],
        );
        await pump(tester, repo);
        String countOn(String key) => tester
            .widgetList<Text>(
              find.descendant(
                of: find.byKey(ValueKey(key)),
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data)
            .last!;
        expect(countOn('partners-chip-all'), '45');
        expect(countOn('partners-chip-featured'), '2');
        expect(countOn('partners-chip-الطعام'), '45');
        expect(repo.probes.single.limit, 1);

        await tester.pumpWidget(const SizedBox());
        await pump(tester, forty5());
        expect(find.byKey(const Key('partners-chip-featured')), findsNothing);
        expect(countOn('partners-chip-all'), '45');
      });

      testWidgets('«الكل» shows no number until the server has said how many '
          'stores there are', (tester) async {
        addTearDown(() => PartnersScreen.showFeaturedRequest.value = false);
        PartnersScreen.showFeaturedRequest.value = true;
        await pump(tester, forty5());
        expect(find.byKey(const Key('partners-chip-all')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('partners-chip-all')),
            matching: find.text('45'),
          ),
          findsNothing,
        );
      });

      testWidgets('folding every section does not make the page load all '
          'its pages; the member\'s scrolling still asks for one', (
        tester,
      ) async {
        final stores = [
          for (var i = 0; i < 5; i++) _store('g$i', tier: PartnerTier.gold),
          for (var i = 0; i < 5; i++) _store('s$i', tier: PartnerTier.silver),
          for (var i = 0; i < 40; i++)
            _store('r${i.toString().padLeft(2, '0')}'),
        ];
        final repo = _Directory(
          [DirectoryPage(stores, total: 50)],
          searches: {'متجر': stores},
        );
        await pump(tester, repo);
        await tester.enterText(
          find.byKey(const Key('partners-search')),
          'متجر',
        );
        await tester.pump(PartnersScreen.searchPause);
        await settle(tester);
        expect(listing.shown, hasLength(20));
        for (final tier in ['gold', 'silver', 'other']) {
          await tester.tap(find.byKey(ValueKey('partners-tier-$tier')));
          await tester.pumpAndSettle();
        }
        expect(find.byType(JovxPartnerCard), findsNothing);
        final asked = repo.pageCalls.length;
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(repo.pageCalls.length, asked, reason: 'a fold asks nothing');

        await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
        await settle(tester);
        final byHand = repo.pageCalls.length;
        expect(byHand, greaterThan(asked), reason: 'the scrolling asks');
        expect(repo.pageCalls[asked].offset, 20);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(repo.pageCalls.length, byHand, reason: 'and nothing chains on');
      });

      testWidgets('a late page of an older list is dropped: a chip tapped '
          'while a page is on its way', (tester) async {
        final repo = _Directory(
          [DirectoryPage(many(45), total: 45)],
          categoryList: const [StoreCategory(id: 'الطعام', name: 'مطاعم')],
        )..pageHolds[20] = Completer<void>();
        await pump(tester, repo);
        await scrollToEnd(tester);
        expect(find.byKey(const Key('partners-more-loading')), findsOneWidget);
        await toTop(tester);
        await chip(tester, 'partners-chip-الطعام');
        repo.pageHolds[20]!.complete();
        await settle(tester);
        // The food list asked its own first page, whatever the late one said.
        expect(listing.filters.categoryId, 'الطعام');
        expect(listing.shown, hasLength(20));
        expect(find.byKey(const Key('partners-more-loading')), findsNothing);
      });
    });

    group('partner hearts', () {
      Finder heartOf(String cardId) => find.descendant(
        of: find.byKey(ValueKey<String>('partner-card-$cardId')),
        matching: find.byKey(const Key('partner-card-favorite')),
      );

      bool filled(WidgetTester tester, String cardId) =>
          tester
              .widget<Icon>(
                find.descendant(
                  of: heartOf(cardId),
                  matching: find.byType(Icon),
                ),
              )
              .icon ==
          Icons.favorite_rounded;

      _Directory directory({Set<String> favouritePartners = const {}}) =>
          _Directory([
            DirectoryPage([
              _store('a', partnerId: 'p-a'),
              _store('b', partnerId: 'p-b'),
              _store('c', partnerId: 'p-c'),
            ], total: 3),
          ], favouritePartners: favouritePartners);

      testWidgets('a heart shows what the account marked, by the Spring id', (
        tester,
      ) async {
        final hearts = _Hearts({'p-b'});
        await pump(tester, directory(), signedIn: true, favourites: hearts);
        expect(filled(tester, 'a'), isFalse);
        expect(filled(tester, 'b'), isTrue);
        expect(filled(tester, 'c'), isFalse);
        expect(hearts.reads, 1);
      });

      testWidgets('tapping a heart goes through the controller to the server', (
        tester,
      ) async {
        final hearts = _Hearts({'p-b'});
        final app = await pump(
          tester,
          directory(),
          signedIn: true,
          favourites: hearts,
        );
        await tester.tap(heartOf('a'));
        await tester.pump();
        expect(filled(tester, 'a'), isTrue, reason: 'turns at once');
        await tester.pump();
        expect(hearts.sets, [('p-a', true)]);
        expect(app.partnerFavourites.isFavourite('p-a'), isTrue);

        await tester.tap(heartOf('b'));
        await tester.pump();
        await tester.pump();
        expect(hearts.sets.last, ('p-b', false));
        expect(filled(tester, 'b'), isFalse);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a refusal turns the heart back and says so', (tester) async {
        final hearts = _Hearts({})..failWith = JovxApiException('HTTP_500');
        await pump(tester, directory(), signedIn: true, favourites: hearts);
        await tester.tap(heartOf('a'));
        await tester.pump();
        await tester.pump();
        expect(filled(tester, 'a'), isFalse);
        expect(
          find.text('تعذر تحديث المفضلة. حاول مرة ثانية.'),
          findsOneWidget,
        );
        await tester.pumpAndSettle(const Duration(seconds: 6));
      });

      testWidgets('a guest sees the hearts; pressing one opens the gate sheet', (
        tester,
      ) async {
        final hearts = _Hearts({'p-a'});
        await pump(tester, directory(), favourites: hearts);
        expect(heartOf('a'), findsOneWidget);
        expect(filled(tester, 'a'), isFalse, reason: 'a guest has no hearts');
        await tester.tap(heartOf('a'));
        await tester.pumpAndSettle();
        expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
        expect(hearts.reads, 0);
        expect(hearts.sets, isEmpty);
      });

      testWidgets('a card without a Spring partner has no heart', (
        tester,
      ) async {
        final repo = _Directory([
          DirectoryPage([
            _store('a', partnerId: 'p-a'),
            // An older server sends no partner id.
            _store('b'),
          ], total: 2),
        ]);
        await pump(tester, repo, signedIn: true, favourites: _Hearts({}));
        expect(heartOf('a'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('partner-card-b')), findsOne);
        expect(heartOf('b'), findsNothing);
      });

      testWidgets('the favorites switch asks the server and shows only what it '
          'answered', (tester) async {
        // The phone's own list says p-c; the server's answer is p-a: the page
        // shows the server's answer, with no filtering of its own.
        final repo = directory(favouritePartners: {'p-a'});
        await pump(tester, repo, signedIn: true, favourites: _Hearts({'p-c'}));
        await tapHeart(tester);

        expect(repo.applied.last.$1.favouritesOnly, isTrue);
        expect(shownNames(tester), ['متجر a']);
        expect(heartOn(tester), isTrue);

        // The heart again: the whole list, as the member left it a moment
        // ago (no request within five seconds).
        final asked = repo.calls.length;
        await tapHeart(tester);
        expect(heartOn(tester), isFalse);
        expect(shownNames(tester), ['متجر a', 'متجر b', 'متجر c']);
        expect(repo.calls.length, asked);
      });

      testWidgets('the heart is shown to a guest, who is asked to sign in '
          'instead of getting a list', (tester) async {
        final repo = directory(favouritePartners: {'p-a'});
        await pump(tester, repo);
        expect(heartButton(), findsOneWidget);
        final asked = repo.calls.length;
        await tester.tap(heartButton());
        await tester.pumpAndSettle();
        expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
        expect(find.text('تسجيل الدخول مطلوب'), findsNothing);
        expect(repo.calls.length, asked, reason: 'nothing is asked');
        expect(heartOn(tester), isFalse);
        expect(listing.filters.favouritesOnly, isFalse);
        expect(shownNames(tester), ['متجر a', 'متجر b', 'متجر c']);
      });

      testWidgets('the legacy list, when the server has no directory, has no '
          'heart', (tester) async {
        await pump(
          tester,
          _Directory(const [], unavailable: true),
          signedIn: true,
          legacy: [_legacy('p1', 'مطعم')],
        );
        expect(heartButton(), findsNothing);
        expect(find.byKey(const Key('partners-search')), findsOneWidget);
        expect(find.text('مطعم'), findsOneWidget);
      });

      testWidgets('switching a heart off inside the favorites list takes the '
          'card out of it, without asking the server again', (tester) async {
        final repo = directory(favouritePartners: {'p-a', 'p-b'});
        final hearts = _Hearts({'p-a', 'p-b'});
        await pump(tester, repo, signedIn: true, favourites: hearts);
        await tapHeart(tester);
        expect(shownNames(tester), ['متجر a', 'متجر b']);
        final asked = repo.applied.length;

        await tester.tap(heartOf('a'));
        await tester.pumpAndSettle();
        expect(hearts.sets, [('p-a', false)]);
        expect(shownNames(tester), ['متجر b']);
        expect(repo.applied, hasLength(asked));

        // A refused removal keeps the card.
        hearts.failWith = JovxApiException('HTTP_500');
        await tester.tap(heartOf('b'));
        await tester.pump();
        await tester.pump();
        expect(shownNames(tester), ['متجر b']);
        expect(filled(tester, 'b'), isTrue);
        await tester.pumpAndSettle(const Duration(seconds: 6));
      });

      testWidgets('the page reset turns the favorites switch off with the '
          'rest of the filters', (tester) async {
        final tab = ValueNotifier<int>(1);
        addTearDown(tab.dispose);
        final repo = directory(favouritePartners: {'p-a'});
        await pump(
          tester,
          repo,
          signedIn: true,
          favourites: _Hearts({'p-a'}),
          activeTab: tab,
        );
        await tapHeart(tester);
        expect(shownNames(tester), ['متجر a']);

        tab.value = 2;
        await tester.pump();
        tab.value = 1;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(heartOn(tester), isFalse);
        expect(shownNames(tester), ['متجر a', 'متجر b', 'متجر c']);
      });
    });

    testWidgets('without the directory there is no featured chip', (
      tester,
    ) async {
      await pump(tester, _Directory(const [], unavailable: true));
      expect(find.text('مميزون'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
