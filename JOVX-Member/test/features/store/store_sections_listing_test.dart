import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart'
    show PartnerTier;
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_sections.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_products_controller.dart';

HomeOffer _product(String id, {bool favorite = false}) => HomeOffer(
  id: id,
  name: 'منتج $id',
  storeName: 'متجر',
  categoryId: 'c1',
  price: 1000,
  memberPrice: 900,
  discountPercent: 10,
  favorite: favorite,
);

StoreSection _section(
  String partner, {
  PartnerTier? tier,
  List<String>? products,
  int? count,
}) {
  final ids = products ?? ['$partner-1', '$partner-2'];
  return StoreSection(
    partnerId: partner,
    partnerName: 'شريك $partner',
    tier: tier,
    storeIds: ['store-$partner'],
    productCount: count ?? ids.length,
    products: [for (final id in ids) _product(id)],
  );
}

/// The Store's server: flat pages by query and offset, sections by category
/// and offset. An older server answers the sections route with 404.
class _Source
    implements StoreProductsSource, StoreSectionsSource, StoreFavoritesSource {
  final flat = <(StoreQuery, int)>[];
  final sectionAsks = <(String, int)>[];
  final pages = <(StoreQuery, int), HomeOfferPage>{};
  final sectionPages = <(String, int), StoreSectionPage>{};
  final holds = <(String, int), Completer<void>>{};
  final marked = <(String, bool)>[];

  /// The sections route is not there (an older server).
  bool noRoute = false;

  /// Every sections request fails.
  bool offline = false;

  /// The next sections request for this offset fails once.
  final failOnce = <int>{};

  Completer<void> hold(String category, int offset) =>
      holds[(category, offset)] = Completer<void>();

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    flat.add((query, offset));
    return pages[(query, offset)] ?? const HomeOfferPage([]);
  }

  @override
  Future<StoreSectionPage> sections(String categoryId, {int offset = 0}) async {
    sectionAsks.add((categoryId, offset));
    final wait = holds.remove((categoryId, offset));
    if (wait != null) await wait.future;
    if (noRoute) throw const StoreSectionsUnsupported();
    if (offline || failOnce.remove(offset)) throw StateError('offline');
    return sectionPages[(categoryId, offset)] ?? const StoreSectionPage([]);
  }

  @override
  Future<List<StoreCategory>> categories() async => const [
    StoreCategory(id: 'c1', name: 'وجبات'),
    StoreCategory(id: 'c2', name: 'ملابس'),
  ];

  @override
  Future<void> setFavorite(String productId, {required bool favorite}) async {
    marked.add((productId, favorite));
  }
}

List<String> _partners(StoreProductsController store) => [
  for (final section in store.sections) section.partnerId,
];

void main() {
  const opening = StoreQuery();
  final meals = opening.withCategory('c1');
  final clothes = opening.withCategory('c2');

  late DateTime now;
  late _Source source;
  late StoreProductsController store;

  StoreProductsController controllerOf(StoreProductsSource source) {
    final result = StoreProductsController(
      source: source,
      clock: () => now,
      randomSeed: () => 1,
    );
    addTearDown(result.dispose);
    return result;
  }

  setUp(() {
    now = DateTime(2026, 12, 15, 12);
    source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([_product('a')], total: 1)
      ..pages[(meals.withText('بيتزا'), 0)] = HomeOfferPage([_product('p')])
      ..pages[(meals, 0)] = HomeOfferPage([_product('m')])
      ..sectionPages[('c1', 0)] = StoreSectionPage(
        [
          _section('g', tier: PartnerTier.gold, count: 14),
          _section('s', tier: PartnerTier.silver),
        ],
        nextOffset: 2,
        total: 5,
      )
      ..sectionPages[('c1', 2)] = StoreSectionPage(
        [_section('b', tier: PartnerTier.bronze), _section('r')],
        nextOffset: 4,
        total: 5,
      )
      ..sectionPages[('c1', 4)] = StoreSectionPage([_section('r2')], total: 5);
    store = controllerOf(source);
  });

  group('a category with nothing else narrowing the list', () {
    test(
      'asks the sections route, not the flat list, and shows sections',
      () async {
        await store.open();
        await store.show(meals);

        expect(source.sectionAsks, [('c1', 0)]);
        expect(source.flat, [(opening, 0)], reason: 'only the opening list');
        expect(store.showsSections, isTrue);
        expect(_partners(store), ['g', 's']);
        expect(store.products, isEmpty);
        expect(store.shownEmpty, isFalse);
        expect(store.total, 5, reason: 'counts sections');
        expect(store.hasMore, isTrue);
        expect(store.sections.first.tier, PartnerTier.gold);
        expect(store.sections.first.hasMore, isTrue);
      },
    );

    test('the next page is asked with the offset the server named, until '
        'the last', () async {
      await store.open();
      await store.show(meals);
      await store.loadMore();
      await store.loadMore();

      expect(source.sectionAsks, [('c1', 0), ('c1', 2), ('c1', 4)]);
      expect(_partners(store), ['g', 's', 'b', 'r', 'r2']);
      expect(store.hasMore, isFalse);
      await store.loadMore();
      expect(source.sectionAsks.length, 3, reason: 'the list has ended');
    });

    test('a partner met again on a later page is not shown twice', () async {
      source.sectionPages[('c1', 2)] = StoreSectionPage(
        [_section('g'), _section('b')],
        nextOffset: null,
        total: 3,
      );
      await store.open();
      await store.show(meals);
      await store.loadMore();

      expect(_partners(store), ['g', 's', 'b']);
    });

    test('an empty category is empty, not failed', () async {
      await store.open();
      await store.show(clothes);

      expect(store.showsSections, isTrue);
      expect(store.shownEmpty, isTrue);
      expect(store.failed, isFalse);
      expect(store.loading, isFalse);
      expect(store.hasMore, isFalse);
    });

    test('the chip for «الكل» goes back to the flat opening list', () async {
      await store.open();
      await store.show(meals);
      await store.show(opening);

      expect(store.showsSections, isFalse);
      expect(source.flat.last, (opening, 0));
    });
  });

  group('anything else narrowing the category shows the flat list', () {
    for (final (name, query) in [
      ('a search text', meals.withText('بيتزا')),
      ('favourites only', meals.withFavoritesOnly(true)),
      (
        'a chosen order',
        meals.withFilters(inStockOnly: false, order: StoreOrder.highestPoints),
      ),
      (
        'the stock filter',
        meals.withFilters(inStockOnly: true, order: StoreOrder.recommended),
      ),
    ]) {
      test('$name inside a category', () async {
        source.pages[(query, 0)] = HomeOfferPage([_product('f')]);
        await store.open();
        await store.show(query);

        expect(source.sectionAsks, isEmpty);
        expect(source.flat.last, (query, 0));
        expect(store.showsSections, isFalse);
        expect([for (final p in store.products) p.id], ['f']);
      });
    }

    test(
      'clearing the search inside the category shows the sections again',
      () async {
        await store.open();
        await store.show(meals.withText('بيتزا'));
        await store.show(meals);

        expect(source.sectionAsks, [('c1', 0)]);
        expect(store.showsSections, isTrue);
      },
    );

    test('a controller whose source has no sections (a partner page) shows '
        'the flat list', () async {
      final plain = controllerOf(_FlatOnly(source));
      await plain.open();
      await plain.show(meals);

      expect(plain.showsSections, isFalse);
      expect([for (final p in plain.products) p.id], ['m']);
      expect(source.sectionAsks, isEmpty);
    });
  });

  group('folding a section', () {
    test('all start open; folding one leaves the others', () async {
      await store.open();
      await store.show(meals);
      expect(store.isCollapsed('g'), isFalse);
      expect(store.isCollapsed('s'), isFalse);

      var notified = 0;
      store.addListener(() => notified++);
      store.toggleSection('g');

      expect(store.isCollapsed('g'), isTrue);
      expect(store.isCollapsed('s'), isFalse);
      expect(notified, 1);
      store.toggleSection('g');
      expect(store.isCollapsed('g'), isFalse);
    });

    test('is kept while the member stays on the category: a search and back, '
        'a next page, a refresh', () async {
      await store.open();
      await store.show(meals);
      store.toggleSection('g');

      await store.show(meals.withText('بيتزا'));
      await store.show(meals);
      expect(store.isCollapsed('g'), isTrue);
      await store.loadMore();
      expect(store.isCollapsed('g'), isTrue);
      await store.refresh();
      expect(store.isCollapsed('g'), isTrue);
    });

    test('is forgotten when the category changes', () async {
      await store.open();
      await store.show(meals);
      store.toggleSection('g');

      await store.show(clothes);
      await store.show(meals);

      expect(store.isCollapsed('g'), isFalse);
    });

    test('is forgotten when the member goes back to «الكل»', () async {
      await store.open();
      await store.show(meals);
      store.toggleSection('g');
      await store.show(opening);
      await store.show(meals);
      expect(store.isCollapsed('g'), isFalse);
    });

    test('is forgotten when the tab is left, however briefly', () async {
      await store.open();
      await store.show(meals);
      store.toggleSection('g');

      store.leave();
      now = now.add(const Duration(seconds: 1));
      await store.resume();
      await store.show(meals);

      expect(store.isCollapsed('g'), isFalse);
    });
  });

  group('leaving the tab', () {
    test('goes back to the opening list, asking nothing', () async {
      await store.open();
      await store.show(meals);
      final asked = source.sectionAsks.length + source.flat.length;

      store.leave();

      expect(store.query, opening);
      expect(store.showsSections, isFalse);
      expect([for (final p in store.products) p.id], ['a']);
      expect(source.sectionAsks.length + source.flat.length, asked);
    });

    test('a page of sections on its way is dropped', () async {
      await store.open();
      await store.show(meals);
      final late = source.hold('c1', 2);
      final more = store.loadMore();
      await Future<void>.delayed(Duration.zero);
      expect(store.loading, isTrue);

      store.leave();
      expect(store.loading, isFalse);
      late.complete();
      await more;

      expect(store.query, opening);
      expect(store.sections, isEmpty);
      expect([for (final p in store.products) p.id], ['a']);
      expect(store.loading, isFalse);
      expect(store.failed, isFalse);
    });

    test('a first page of sections on its way is dropped too', () async {
      await store.open();
      final late = source.hold('c1', 0);
      final showing = store.show(meals);
      await Future<void>.delayed(Duration.zero);
      expect(store.waitingForFirstPage, isTrue);

      store.leave();
      late.complete();
      await showing;

      expect(store.query, opening);
      expect(store.showsSections, isFalse);
      expect(store.failed, isFalse);
    });

    test(
      'a failing page of sections does not mark the opening list failed',
      () async {
        await store.open();
        final late = source.hold('c1', 0);
        final showing = store.show(meals);
        await Future<void>.delayed(Duration.zero);
        store.leave();
        source.offline = true;
        late.complete();
        await showing;

        expect(store.failed, isFalse);
        expect(store.shownEmpty, isFalse);
      },
    );
  });

  group('failures', () {
    test(
      'a first page that fails says so, and the retry asks it again',
      () async {
        source.offline = true;
        await store.open();
        await store.show(meals);

        expect(store.failed, isTrue);
        expect(store.shownEmpty, isTrue);
        expect(store.loading, isFalse);

        source.offline = false;
        await store.loadMore();
        expect(source.sectionAsks.last, ('c1', 0));
        expect(store.failed, isFalse);
        expect(_partners(store), ['g', 's']);
      },
    );

    test('a later page that fails keeps the sections, and the retry asks the '
        'same offset', () async {
      await store.open();
      await store.show(meals);
      source.failOnce.add(2);
      await store.loadMore();

      expect(store.failed, isTrue);
      expect(_partners(store), ['g', 's']);

      await store.loadMore();
      expect(source.sectionAsks.last, ('c1', 2));
      expect(store.failed, isFalse);
      expect(_partners(store), ['g', 's', 'b', 'r']);
    });
  });

  group('a server without the sections route', () {
    test(
      'answers the category as the flat list it was, and says nothing',
      () async {
        source.noRoute = true;
        await store.open();
        await store.show(meals);

        expect(source.sectionAsks, [('c1', 0)]);
        expect(source.flat.last, (meals, 0));
        expect(store.showsSections, isFalse);
        expect([for (final p in store.products) p.id], ['m']);
        expect(store.failed, isFalse);
        expect(store.loading, isFalse);
      },
    );

    test('is remembered: no category asks the route again', () async {
      source.noRoute = true;
      source.pages[(clothes, 0)] = HomeOfferPage([_product('k')]);
      await store.open();
      await store.show(meals);
      await store.show(clothes);
      await store.show(meals);
      await store.refresh();

      expect(source.sectionAsks, [('c1', 0)], reason: 'the one that found out');
      expect(source.flat.last, (meals, 0));
      expect(store.showsSections, isFalse);
    });

    test(
      'any other failure is not that: it fails, and asks the route again',
      () async {
        source.offline = true;
        await store.open();
        await store.show(meals);
        expect(store.failed, isTrue);
        expect(source.flat.any((ask) => ask.$1 == meals), isFalse);

        source.offline = false;
        await store.loadMore();
        expect(source.sectionAsks, [('c1', 0), ('c1', 0)]);
        expect(store.showsSections, isTrue);
      },
    );

    test('a later page refused is a failure, not a mixed list', () async {
      await store.open();
      await store.show(meals);
      source.noRoute = true;
      await store.loadMore();

      expect(store.failed, isTrue);
      expect(_partners(store), ['g', 's']);
      expect(source.flat.any((ask) => ask.$1 == meals), isFalse);
    });
  });

  group('hearts', () {
    test(
      'the server says which products are favourites, in every section',
      () async {
        source.sectionPages[('c1', 0)] = StoreSectionPage([
          StoreSection(
            partnerId: 'g',
            partnerName: 'شريك g',
            tier: PartnerTier.gold,
            storeIds: const ['store-g'],
            productCount: 2,
            products: [_product('g-1', favorite: true), _product('g-2')],
          ),
        ]);
        await store.open();
        await store.show(meals);

        expect(store.isFavorite('g-1'), isTrue);
        expect(store.isFavorite('g-2'), isFalse);
      },
    );

    test(
      'turning one tells the server and shows everywhere the product is',
      () async {
        await store.open();
        await store.show(meals);

        expect(await store.toggleFavorite('g-1'), isTrue);

        expect(source.marked, [('g-1', true)]);
        expect(store.isFavorite('g-1'), isTrue);
        // The opening list shows the same product: its heart is the same.
        store.leave();
        expect(store.isFavorite('g-1'), isTrue);
      },
    );
  });
}

/// A source that is only the flat list, as a partner page's is.
class _FlatOnly implements StoreProductsSource {
  _FlatOnly(this.inner);
  final _Source inner;

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) => inner.products(query, offset: offset, seed: seed);

  @override
  Future<List<StoreCategory>> categories() => inner.categories();
}
