import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_rating_badge.dart';
import 'package:jovx_flutter_clean/features/partners/data/partner_directory_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_directory_controller.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_tier_frame.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partners_screen.dart';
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
  return (SpringPartnerDirectoryRepository(api: spring.JovxApi(dio)), server);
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
}) =>
    DirectoryStore(
      id: id,
      name: 'متجر $id',
      category: 'الطعام',
      discountPercent: 10,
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

class _Directory implements PartnerDirectoryRepository {
  _Directory(
    this.pages, {
    this.unavailable = false,
    this.searches = const {},
    this.searchFails = false,
  });
  final List<DirectoryPage> pages;
  final bool unavailable;

  /// The server's answer to each search text; others find nothing.
  final Map<String, List<DirectoryStore>> searches;
  final bool searchFails;

  /// When set, a search waits for the completer of its text.
  Map<String, Completer<void>>? holds;
  final asked = <(double?, double?, int)>[];
  final searched = <String>[];

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    String? query,
  }) async {
    if (query != null) {
      searched.add(query);
      await holds?[query]?.future;
      if (searchFails) throw StateError('offline');
      final found = searches[query] ?? const <DirectoryStore>[];
      return DirectoryPage(found, total: found.length);
    }
    asked.add((latitude, longitude, offset));
    if (unavailable) throw const PartnerDirectoryUnavailable();
    return pages[asked.length - 1];
  }
}

class _GuestController extends JovxController {
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> loadExperience({bool force = false}) async {}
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
      await repository.stores(query: '  غسالة ');
      await repository.stores(query: '   ');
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

    test('sends no location when only half of it is known', () async {
      final (repository, server) = _api(
        (_) => (200, {'total': 0, 'items': <Object>[]}),
      );
      await repository.stores(latitude: 33.5);
      final query = server.requests.single.queryParameters;
      expect(query.containsKey('lat'), isFalse);
      expect(query.containsKey('lng'), isFalse);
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

    test('a search keeps the server matches and leaves the list alone', () async {
      final repository = _Directory(
        [DirectoryPage([_store('a'), _store('b')], total: 2)],
        searches: {'غسالة': [_store('b')]},
      );
      final controller = PartnerDirectoryController(repository);
      await controller.load(latitude: 1, longitude: 2);
      await controller.search('  غسالة ');
      expect(repository.searched, ['غسالة']);
      expect(controller.searchQuery, 'غسالة');
      expect(controller.searchResults!.map((s) => s.id), ['b']);
      expect(controller.stores.map((s) => s.id), ['a', 'b']);

      await controller.search('');
      expect(controller.searchResults, isNull);
      expect(controller.searchQuery, isEmpty);
      expect(repository.searched, hasLength(1));
    });

    test('only the answer to the latest search is kept', () async {
      final repository = _Directory(
        const [],
        searches: {'غس': [_store('a')], 'غسالة': [_store('b')]},
      )..holds = {'غس': Completer<void>()};
      final controller = PartnerDirectoryController(repository);
      final first = controller.search('غس');
      await controller.search('غسالة');
      repository.holds!['غس']!.complete();
      await first;
      expect(controller.searchQuery, 'غسالة');
      expect(controller.searchResults!.map((s) => s.id), ['b']);
      expect(controller.searching, isFalse);
    });

    test('a failed search says so and keeps no results', () async {
      final repository = _Directory(const [], searchFails: true);
      final controller = PartnerDirectoryController(repository);
      await controller.search('غسالة');
      expect(controller.searchFailed, isTrue);
      expect(controller.searchResults, isNull);
      expect(controller.searching, isFalse);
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
  });

  group('partners page', () {
    Future<void> pump(
      WidgetTester tester,
      PartnerDirectoryRepository repo, {
      double width = 390,
      double textScale = 1,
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
      final controller = _GuestController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: PartnersScreen(
                controller: controller,
                directoryRepository: repo,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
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
        expect(find.byKey(ValueKey('partner-tier-frame-$tier')), findsOneWidget);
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

    testWidgets('the search shows what the server matched, then the list again', (
      tester,
    ) async {
      final repo = _Directory(
        [
          DirectoryPage([_store('a'), _store('b'), _store('c')], total: 3),
        ],
        // "غسالة" is a product of store b only: nothing on the card says so.
        searches: {'غسالة': [_store('b')]},
      );
      await pump(tester, repo);
      expect(find.text('متجر a'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('partners-search')), 'غسالة');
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
    });

    testWidgets('a failed search offers to try again', (tester) async {
      final repo = _Directory(
        [DirectoryPage([_store('a')], total: 1)],
        searchFails: true,
      );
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

    for (final (width, scale) in const [(338.0, 1.0), (390.0, 1.3), (338.0, 1.3)]) {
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

    testWidgets('a request from Home opens the whole list in the server order', (
      tester,
    ) async {
      addTearDown(() => PartnersScreen.showAllRequest.value = false);
      await pump(
        tester,
        _Directory([
          DirectoryPage([
            _store('g', tier: PartnerTier.gold),
            _store('s', tier: PartnerTier.silver),
            _store('r'),
          ], total: 3),
        ]),
      );
      // The member had narrowed the list to the featured partners.
      await tester.tap(find.text('مميزون'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('متجر r'), findsNothing);

      PartnersScreen.showAllRequest.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final names = tester
          .widgetList<Text>(find.textContaining('متجر '))
          .map((text) => text.data)
          .toList();
      expect(names, ['متجر g', 'متجر s', 'متجر r']);
      expect(PartnersScreen.showAllRequest.value, isFalse);
      expect(tester.takeException(), isNull);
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
