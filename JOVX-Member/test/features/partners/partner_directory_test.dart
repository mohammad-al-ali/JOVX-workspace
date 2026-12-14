import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_rating_badge.dart';
import 'package:jovx_flutter_clean/features/partners/data/partner_directory_repository.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart'
    show JovxApiException;
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_favourites_repository.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_directory_controller.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_tier_frame.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partners_screen.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/partners_category_rail.dart';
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

/// Answers like the server: the whole list with the default filters, the
/// filtered list otherwise (the category is matched by name here).
class _Directory implements PartnerDirectoryRepository {
  _Directory(
    this.pages, {
    this.unavailable = false,
    this.searches = const {},
    this.searchFails = false,
    this.categoryList = const [],
    this.open = const {},
    this.favouritePartners = const {},
  });
  final List<DirectoryPage> pages;
  final bool unavailable;

  /// The server's answer to each search text; others find nothing.
  final Map<String, List<DirectoryStore>> searches;
  final bool searchFails;
  final List<StoreCategory> categoryList;

  /// Ids of the stores open now.
  final Set<String> open;

  /// The Spring partners the signed-in account marked: the server keeps only
  /// their stores when the favorites are asked for.
  final Set<String> favouritePartners;

  /// When set, a filtered request waits for the completer of its text.
  Map<String, Completer<void>>? holds;
  final asked = <(double?, double?, int)>[];
  final applied = <(DirectoryFilters, double?, double?)>[];
  int _page = 0;

  /// The search texts sent.
  List<String> get searched => [
    for (final (filters, _, _) in applied)
      if (filters.text.isNotEmpty) filters.text,
  ];

  List<DirectoryStore> get _everyone => [
    for (final page in pages) ...page.items,
  ];

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async {
    if (filters.isDefault) {
      asked.add((latitude, longitude, offset));
      if (unavailable) throw const PartnerDirectoryUnavailable();
      final index = offset == 0 ? 0 : _page;
      _page = index + 1;
      return pages[index];
    }
    applied.add((filters, latitude, longitude));
    await holds?[filters.text]?.future;
    if (searchFails) throw StateError('offline');
    var found = filters.text.isEmpty
        ? _everyone
        : (searches[filters.text] ?? const <DirectoryStore>[]);
    found = [
      for (final store in found)
        if ((filters.categoryId == null ||
                store.category == filters.categoryId) &&
            switch (filters.tier) {
              DirectoryTierFilter.any => true,
              DirectoryTierFilter.featured => store.tier != null,
              DirectoryTierFilter.gold => store.tier == PartnerTier.gold,
              DirectoryTierFilter.silver => store.tier == PartnerTier.silver,
              DirectoryTierFilter.bronze => store.tier == PartnerTier.bronze,
            } &&
            (!filters.openNow || open.contains(store.id)) &&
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
    }
    return DirectoryPage(found, total: found.length);
  }

  int categoriesAsked = 0;

  @override
  Future<List<StoreCategory>> categories() async {
    categoriesAsked++;
    return categoryList;
  }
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
          tier: DirectoryTierFilter.gold,
          openNow: true,
          sort: DirectorySort.discount,
          favouritesOnly: true,
        ),
      );
      final request = server.requests.single;
      expect(request.path, '/api/v1/member/stores');
      expect(request.queryParameters, {
        'q': 'غسالة',
        'categoryId': 'c-1',
        'tier': 'GOLD',
        'sort': 'DISCOUNT_DESC',
        'openNow': true,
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
        filters: const DirectoryFilters(tier: DirectoryTierFilter.gold),
      );
      final request = server.requests.single;
      expect(request.path, '/api/v1/public/stores');
      expect(request.queryParameters.containsKey('favouritesOnly'), isFalse);
    });

    test('the favorites list keeps the page and total of the member\'s route',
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
    });

    test('a session that ended on the favorites route is a failure, not "no '
        'directory"', () async {
      final (repository, _) = _api((_) => (401, {'code': 'UNAUTHENTICATED'}));
      await expectLater(
        repository.stores(filters: const DirectoryFilters(favouritesOnly: true)),
        throwsA(
          isA<JovxApiException>().having((e) => e.code, 'code', 'AUTH_REQUIRED'),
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

    test('sends the category, tier, order and "open now"', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'offset': 0, 'limit': 50, 'items': []}),
      );
      await repository.stores(
        latitude: 33.5,
        longitude: 36.3,
        filters: const DirectoryFilters(
          categoryId: 'c-1',
          tier: DirectoryTierFilter.featured,
          openNow: true,
          sort: DirectorySort.nearest,
        ),
      );
      final query = server.requests.single.queryParameters;
      expect(query['categoryId'], 'c-1');
      expect(query['tier'], 'FEATURED');
      expect(query['openNow'], true);
      expect(query['sort'], 'NEAREST');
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
      expect(
        server.requests.first.queryParameters.containsKey('openNow'),
        isFalse,
      );
      expect(server.requests.last.queryParameters['sort'], 'DISCOUNT_DESC');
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

    test('stores of one partner become one entry at the nearest distance', () {
      final entries = directoryEntries(
        [_store('s1', distance: 4000), _store('s2', distance: 900)],
        [
          _legacy('p1', 'مطعم', branches: ['s1', 's2']),
        ],
      );
      expect(entries.single.distanceKm, .9);
      expect(
        entries.single.storeIds,
        ['s1', 's2'],
        reason: "the card's page lists the products of both stores",
      );
    });

    test("a filter that shows a card for one store keeps its page's stores", () {
      final legacy = [
        _legacy('p1', 'مطعم', branches: ['s1', 's2']),
      ];
      final everyone = directoryEntries(
        [_store('s1'), _store('s2'), _store('s3')],
        legacy,
      );
      // Open now, a category or a search left only one of the two stores.
      final shown = directoryEntries([_store('s2')], legacy);
      expect(shown.single.storeIds, ['s2']);

      final stores = partnerPageStoreIds(everyone: everyone, shown: shown);
      expect(stores['p1'], ['s1', 's2']);
      expect(stores['s3'], ['s3']);
    });

    test('a card shown only by the filtered answer keeps its own stores', () {
      final shown = directoryEntries([_store('s9')], const []);
      expect(
        partnerPageStoreIds(everyone: const [], shown: shown)['s9'],
        ['s9'],
      );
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
    test('loads every page until the total', () async {
      final repository = _Directory([
        DirectoryPage([_store('a'), _store('b')], total: 3),
        DirectoryPage([_store('c')], total: 3),
      ]);
      final controller = PartnerDirectoryController(repository);
      await controller.load(latitude: 1, longitude: 2);
      expect(controller.ready, isTrue);
      expect(controller.stores.map((s) => s.id), ['a', 'b', 'c']);
      expect(repository.asked, [(1.0, 2.0, 0), (1.0, 2.0, 2)]);
      expect(controller.loadedFor(1, 2), isTrue);
      expect(controller.loadedFor(null, null), isFalse);
    });

    test('an older server leaves it unavailable and asks no more', () async {
      final repository = _Directory(const [], unavailable: true);
      final controller = PartnerDirectoryController(repository);
      await controller.load();
      await controller.load();
      expect(controller.status, PartnerDirectoryStatus.unavailable);
      expect(repository.asked, hasLength(1));
    });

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
        final controller = PartnerDirectoryController(repository);
        await controller.load(latitude: 1, longitude: 2);
        await controller.search('  غسالة ');
        expect(repository.searched, ['غسالة']);
        expect(controller.filters.text, 'غسالة');
        expect(controller.shown!.map((s) => s.id), ['b']);
        expect(controller.stores.map((s) => s.id), ['a', 'b']);

        await controller.search('');
        expect(controller.results, isNull);
        expect(controller.filters.isDefault, isTrue);
        expect(controller.shown!.map((s) => s.id), ['a', 'b']);
        expect(repository.searched, hasLength(1));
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
      final controller = PartnerDirectoryController(repository);
      final first = controller.search('غس');
      await controller.search('غسالة');
      repository.holds!['غس']!.complete();
      await first;
      expect(controller.filters.text, 'غسالة');
      expect(controller.results!.map((s) => s.id), ['b']);
      expect(controller.resultsLoading, isFalse);
    });

    test('a failed request says so and keeps no results', () async {
      final repository = _Directory(const [], searchFails: true);
      final controller = PartnerDirectoryController(repository);
      await controller.search('غسالة');
      expect(controller.resultsFailed, isTrue);
      expect(controller.results, isNull);
      expect(controller.resultsLoading, isFalse);
    });

    test('a text longer than the server accepts is cut', () async {
      final repository = _Directory(const []);
      final controller = PartnerDirectoryController(repository);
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
      final controller = PartnerDirectoryController(repository);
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
        final controller = PartnerDirectoryController(repository);
        await controller.load();
        await controller.apply(
          const DirectoryFilters(sort: DirectorySort.nearest),
        );
        expect(repository.applied.last.$2, isNull);

        await controller.load(latitude: 1, longitude: 2);
        expect(repository.applied.last.$2, 1);
        expect(controller.shown!.map((s) => s.id), ['near', 'far']);
      },
    );

    test('the favorites switch is part of the filters', () {
      const filters = DirectoryFilters();
      expect(filters.isDefault, isTrue);
      final mine = filters.copyWith(favouritesOnly: true);
      expect(mine.favouritesOnly, isTrue);
      expect(mine.isDefault, isFalse);
      expect(mine, isNot(filters));
      expect(mine, const DirectoryFilters(favouritesOnly: true));
      expect(mine.hashCode, const DirectoryFilters(favouritesOnly: true).hashCode);
      expect(mine.copyWith(text: 'x').favouritesOnly, isTrue);
      expect(mine.copyWith(favouritesOnly: false), filters);
    });

    test('the favorites are the server\'s list, and reset leaves them', () async {
      final repository = _Directory(
        [
          DirectoryPage([
            _store('a', partnerId: 'p-a'),
            _store('b', partnerId: 'p-b'),
          ], total: 2),
        ],
        favouritePartners: {'p-b'},
      );
      final controller = PartnerDirectoryController(repository);
      await controller.load();
      await controller.apply(const DirectoryFilters(favouritesOnly: true));
      expect(repository.applied.last.$1.favouritesOnly, isTrue);
      expect(controller.shown!.map((s) => s.id), ['b']);

      await controller.reset();
      expect(controller.filters.favouritesOnly, isFalse);
      expect(controller.shown!.map((s) => s.id), ['a', 'b']);
    });

    test('a partner switched off leaves the favorites list only', () async {
      final repository = _Directory(
        [
          DirectoryPage([
            _store('a1', partnerId: 'p-a'),
            _store('a2', partnerId: 'p-a'),
            _store('b', partnerId: 'p-b'),
          ], total: 3),
        ],
        favouritePartners: {'p-a', 'p-b'},
      );
      final controller = PartnerDirectoryController(repository);
      await controller.load();
      controller.leaveFavourites('p-a');
      expect(controller.shown!.map((s) => s.id), ['a1', 'a2', 'b']);

      await controller.apply(const DirectoryFilters(favouritesOnly: true));
      expect(controller.shown!.map((s) => s.id), ['a1', 'a2', 'b']);
      controller.leaveFavourites('p-a');
      expect(controller.shown!.map((s) => s.id), ['b']);
      expect(
        repository.applied,
        hasLength(1),
        reason: 'the list is not asked for again',
      );
      controller.leaveFavourites('unknown');
      expect(controller.shown!.map((s) => s.id), ['b']);
    });

    test('reset shows the whole list in the server order', () async {
      final repository = _Directory([
        DirectoryPage([
          _store('a'),
          _store('b', tier: PartnerTier.gold),
        ], total: 2),
      ]);
      final controller = PartnerDirectoryController(repository);
      await controller.load();
      await controller.apply(
        const DirectoryFilters(tier: DirectoryTierFilter.featured),
      );
      expect(controller.shown!.map((s) => s.id), ['b']);
      await controller.reset();
      expect(controller.shown!.map((s) => s.id), ['a', 'b']);
    });
  });

  group('partners page', () {
    Future<_GuestController> pump(
      WidgetTester tester,
      PartnerDirectoryRepository repo, {
      double width = 390,
      double textScale = 1,
      (double, double)? location,
      ValueListenable<int>? activeTab,
      bool signedIn = false,
      PartnerFavouritesRepository? favourites,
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
      tester.view.physicalSize = Size(width, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = _GuestController(favourites)..signedIn = signedIn;
      addTearDown(controller.dispose);
      if (location != null)
        controller.setLocalLocation(location.$1, location.$2);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: PartnersScreen(
                controller: controller,
                directoryRepository: repo,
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
      // Gold, silver and bronze in their frames; regular has none, and there
      // is no tier pill any more.
      for (final tier in ['gold', 'silver', 'bronze']) {
        expect(
          find.byKey(ValueKey('partner-tier-frame-$tier')),
          findsOneWidget,
        );
      }
      expect(find.byType(PartnerTierFrame), findsNWidgets(3));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('partner-card-r')),
          matching: find.byType(PartnerTierFrame),
        ),
        findsNothing,
      );
      expect(find.text('ذهبي'), findsNothing);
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

    testWidgets(
      'the filter sheet asks the server, and each filter can be removed',
      (tester) async {
        final repo = _Directory(
          [
            DirectoryPage([
              _store('g', tier: PartnerTier.gold),
              _store('g2', tier: PartnerTier.gold),
              _store('s', tier: PartnerTier.silver),
            ], total: 3),
          ],
          open: {'g'},
        );
        await pump(tester, repo);
        await tester.tap(find.byKey(const Key('partners-filter')));
        await tester.pumpAndSettle();
        // A guest has no favorites to filter.
        expect(
          find.byKey(const Key('partners-filter-favorites')),
          findsNothing,
        );
        await tester.tap(find.byKey(const Key('partners-filter-tier-gold')));
        await tester.tap(find.byKey(const Key('partners-filter-open-now')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('partners-filter-apply')));
        await tester.pumpAndSettle();

        final (filters, _, _) = repo.applied.last;
        expect(filters.tier, DirectoryTierFilter.gold);
        expect(filters.openNow, isTrue);
        expect(shownNames(tester), ['متجر g']);
        expect(find.byKey(const Key('partners-active-tier')), findsOneWidget);
        expect(
          find.byKey(const Key('partners-active-open-now')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('partners-filter')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );

        // Removing "open now" keeps the tier.
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('partners-active-open-now')),
            matching: find.byTooltip('إزالة الفلتر'),
          ),
        );
        await tester.pumpAndSettle();
        expect(shownNames(tester), ['متجر g', 'متجر g2']);
        expect(find.byKey(const Key('partners-active-open-now')), findsNothing);

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('partners-active-tier')),
            matching: find.byTooltip('إزالة الفلتر'),
          ),
        );
        await tester.pumpAndSettle();
        expect(shownNames(tester), ['متجر g', 'متجر g2', 'متجر s']);
        expect(find.byKey(const Key('partners-active-tier')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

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
        // The card's line is the category, then the distance when known.
        expect(find.textContaining(' · 1.2 كم'), findsOneWidget);
        expect(find.textContaining(' · 9.0 كم'), findsOneWidget);
        expect(find.textContaining('كم'), findsNWidgets(2));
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
        await tester.tap(find.byKey(const Key('partners-filter')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('partners-filter-favorites')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('partners-filter-apply')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('partners-active-favorites')),
          findsOneWidget,
        );
        expect(find.text('المفضلة فاضية حالياً'), findsOneWidget);

        PartnersScreen.showFeaturedRequest.value = true;
        await settle(tester);
        expect(
          find.byKey(const Key('partners-active-favorites')),
          findsNothing,
        );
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
        await tester.tap(find.byKey(const Key('partners-filter')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('partners-filter-favorites')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('partners-filter-apply')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('partners-active-favorites')),
          findsOneWidget,
        );
        final before = repo.applied.length;

        tab.value = 2; // Store tab.
        await tester.pump();
        tab.value = 1;
        await settle(tester);

        expectOriginalState(tester, repo);
        expect(
          find.byKey(const Key('partners-active-favorites')),
          findsNothing,
        );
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

      // D4.
      testWidgets('a tier heading folds and opens only its own cards', (
        tester,
      ) async {
        await pump(tester, sections());
        for (final id in ['g1', 'g2', 'g3', 's1', 'r1', 'r2']) {
          expect(card(id), findsOneWidget);
        }
        final grids = find.byType(SliverGrid).evaluate().length;

        await tester.tap(heading('gold'));
        await tester.pumpAndSettle();
        for (final id in ['g1', 'g2', 'g3']) {
          expect(card(id), findsNothing);
        }
        for (final id in ['s1', 'r1', 'r2']) {
          expect(card(id), findsOneWidget);
        }
        // No grid is kept for the folded section.
        expect(find.byType(SliverGrid), findsNWidgets(grids - 1));
        expect(heading('gold'), findsOneWidget);

        await tester.tap(heading('gold'));
        await tester.pumpAndSettle();
        for (final id in ['g1', 'g2', 'g3', 's1', 'r1', 'r2']) {
          expect(card(id), findsOneWidget);
        }
        expect(find.byType(SliverGrid), findsNWidgets(grids));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the heading is a 48 high button with an arrow turning '
          'half a round, in right-to-left', (tester) async {
        final semantics = tester.ensureSemantics();
        await pump(tester, sections());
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
        final centre = tester.getSize(find.byType(CustomScrollView)).width / 2;
        // Gold has three cards: the third sits alone in the middle. Silver
        // and the others have their own rows.
        expect(tester.getCenter(card('g3')).dx, closeTo(centre, 1));
        expect(tester.getCenter(card('s1')).dx, closeTo(centre, 1));
        expect(tester.getCenter(card('g1')).dx, isNot(closeTo(centre, 20)));

        await tester.tap(heading('silver'));
        await tester.pumpAndSettle();
        expect(tester.getCenter(card('g3')).dx, closeTo(centre, 1));
        expect(tester.getCenter(card('r1')).dx, isNot(closeTo(centre, 20)));
        expect(card('s1'), findsNothing);
      });

      testWidgets('a folded section stays folded after opening another page '
          'and coming back', (tester) async {
        await pump(tester, sections());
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
        await tester.tap(find.byKey(const Key('partners-chip-all')));
        await settle(tester);
        expect(card('g1'), findsOneWidget);

        // Tapping the chip already on does not forget them.
        await tester.tap(heading('silver'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('partners-chip-all')));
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

    group('partner hearts', () {
      Finder heartOf(String cardId) => find.descendant(
        of: find.byKey(ValueKey<String>('partner-card-$cardId')),
        matching: find.byKey(const Key('partner-card-favorite')),
      );

      bool filled(WidgetTester tester, String cardId) => tester
          .widget<Icon>(
            find.descendant(of: heartOf(cardId), matching: find.byType(Icon)),
          )
          .icon ==
          Icons.favorite_rounded;

      VoidCallback? onTapOf(WidgetTester tester, String cardId) =>
          tester.widget<InkWell>(heartOf(cardId)).onTap;

      _Directory directory({Set<String> favouritePartners = const {}}) =>
          _Directory(
            [
              DirectoryPage([
                _store('a', partnerId: 'p-a'),
                _store('b', partnerId: 'p-b'),
                _store('c', partnerId: 'p-c'),
              ], total: 3),
            ],
            favouritePartners: favouritePartners,
          );

      testWidgets('a heart shows what the account marked, by the Spring id',
          (tester) async {
        final hearts = _Hearts({'p-b'});
        await pump(tester, directory(), signedIn: true, favourites: hearts);
        expect(filled(tester, 'a'), isFalse);
        expect(filled(tester, 'b'), isTrue);
        expect(filled(tester, 'c'), isFalse);
        expect(hearts.reads, 1);
      });

      testWidgets('tapping a heart goes through the controller to the server',
          (tester) async {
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
        expect(find.text('تعذر تحديث المفضلة. حاول مرة ثانية.'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 6));
      });

      testWidgets('a guest sees the hearts but cannot press them', (
        tester,
      ) async {
        final hearts = _Hearts({'p-a'});
        await pump(tester, directory(), favourites: hearts);
        expect(heartOf('a'), findsOneWidget);
        expect(filled(tester, 'a'), isFalse, reason: 'a guest has no hearts');
        expect(onTapOf(tester, 'a'), isNull);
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
        await pump(
          tester,
          repo,
          signedIn: true,
          favourites: _Hearts({'p-c'}),
        );
        await tester.tap(find.byKey(const Key('partners-filter')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('partners-filter-favorites')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('partners-filter-apply')));
        await tester.pumpAndSettle();

        expect(repo.applied.last.$1.favouritesOnly, isTrue);
        expect(shownNames(tester), ['متجر a']);
        expect(
          find.byKey(const Key('partners-active-favorites')),
          findsOneWidget,
        );

        // Removing the filter from its chip asks for the whole list again.
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('partners-active-favorites')),
            matching: find.byTooltip('إزالة الفلتر'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('partners-active-favorites')),
          findsNothing,
        );
        expect(shownNames(tester), ['متجر a', 'متجر b', 'متجر c']);
      });

      testWidgets('the favorites switch is not offered to a guest', (
        tester,
      ) async {
        await pump(tester, directory());
        await tester.tap(find.byKey(const Key('partners-filter')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('partners-filter-favorites')),
          findsNothing,
        );
      });

      testWidgets('switching a heart off inside the favorites list takes the '
          'card out of it, without asking the server again', (tester) async {
        final repo = directory(favouritePartners: {'p-a', 'p-b'});
        final hearts = _Hearts({'p-a', 'p-b'});
        await pump(tester, repo, signedIn: true, favourites: hearts);
        await tester.tap(find.byKey(const Key('partners-filter')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('partners-filter-favorites')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('partners-filter-apply')));
        await tester.pumpAndSettle();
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
        await tester.tap(find.byKey(const Key('partners-filter')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('partners-filter-favorites')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('partners-filter-apply')));
        await tester.pumpAndSettle();
        expect(shownNames(tester), ['متجر a']);

        tab.value = 2;
        await tester.pump();
        tab.value = 1;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('partners-active-favorites')),
          findsNothing,
        );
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
