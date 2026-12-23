import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_products_controller.dart';

HomeOffer _product(String id) => HomeOffer(
  id: id,
  name: 'منتج $id',
  storeName: 'متجر',
  price: 1000,
  memberPrice: 900,
  discountPercent: 10,
);

typedef _Ask = (StoreQuery query, int offset, int? seed);

/// A server of the Store's list: it answers pages by query and offset, and
/// can refuse the random order the way an older server does.
class _Source implements StoreProductsSource {
  final asked = <_Ask>[];
  final pages = <(StoreQuery, int), HomeOfferPage>{};
  final holds = <(StoreQuery, int), Completer<void>>{};

  /// Throws [StoreRandomUnsupported] for a request that carries a seed.
  bool oldServer = false;

  /// Throws [StoreRandomUnsupported] for a seeded request with a search text
  /// only: the server's 400 to a text it refuses.
  bool refusesSeededText = false;

  /// Throws this for any request that carries a seed.
  Object? failRandom;

  /// Throws for every request.
  bool offline = false;

  Completer<void> hold(StoreQuery query, int offset) =>
      holds[(query, offset)] = Completer<void>();

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    asked.add((query, offset, seed));
    final wait = holds.remove((query, offset));
    if (wait != null) await wait.future;
    if (offline) throw StateError('offline');
    if (seed != null) {
      if (oldServer) throw const StoreRandomUnsupported();
      if (refusesSeededText && query.text.isNotEmpty) {
        throw const StoreRandomUnsupported();
      }
      final error = failRandom;
      if (error != null) throw error;
    }
    return pages[(query, offset)] ?? const HomeOfferPage([]);
  }

  @override
  Future<List<StoreCategory>> categories() async => const [];
}

List<String> _ids(StoreProductsController store) => [
  for (final product in store.products) product.id,
];

void main() {
  const opening = StoreQuery();
  final coffee = opening.withText('قهوة');
  const mine = StoreQuery(favoritesOnly: true);
  const discounts = StoreQuery(order: StoreOrder.biggestDiscount);

  late DateTime now;
  late _Source source;
  late StoreProductsController store;
  late int made;

  /// The seeds the controller makes: 1000, 1001, ...
  int makeSeed() => 1000 + made++;

  void away(Duration time) => now = now.add(time);

  StoreProductsController controller({bool randomOpening = true}) {
    final result = StoreProductsController(
      source: source,
      clock: () => now,
      randomSeed: makeSeed,
      randomOpening: randomOpening,
    );
    addTearDown(result.dispose);
    return result;
  }

  setUp(() {
    now = DateTime(2026, 12, 15, 12);
    made = 0;
    source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(
        [_product('a'), _product('b')],
        nextOffset: 2,
        total: 5,
      )
      ..pages[(opening, 2)] = HomeOfferPage(
        [_product('c'), _product('d')],
        nextOffset: 4,
        total: 5,
      )
      ..pages[(opening, 4)] = HomeOfferPage([_product('e')], total: 5)
      ..pages[(coffee, 0)] = HomeOfferPage([_product('x')])
      ..pages[(mine, 0)] = HomeOfferPage([_product('a')])
      ..pages[(discounts, 0)] = HomeOfferPage([_product('z')]);
    store = controller();
  });

  group('one seed per listing', () {
    test('is made when the first page is asked, and no earlier', () async {
      expect(made, 0, reason: 'a controller that is not opened asks nothing');
      await store.open();
      expect(made, 1);
      expect(source.asked, [(opening, 0, 1000)]);
    });

    test('is the same for every later page of the listing', () async {
      await store.open();
      await store.loadMore();
      await store.loadMore();

      expect(source.asked, [
        (opening, 0, 1000),
        (opening, 2, 1000),
        (opening, 4, 1000),
      ]);
      expect(_ids(store), ['a', 'b', 'c', 'd', 'e']);
      expect(made, 1, reason: 'scrolling never reshuffles');
    });

    test('is new on a pull to refresh', () async {
      await store.open();
      await store.loadMore();
      await store.refresh();
      await store.loadMore();

      expect(source.asked.map((ask) => ask.$3), [1000, 1000, 1001, 1001]);
    });

    test('is new when the opening list is asked for by hand again', () async {
      await store.open();
      await store.show(coffee);
      await store.show(opening);

      expect(source.asked.map((ask) => (ask.$1, ask.$3)), [
        (opening, 1000),
        (coffee, 1001),
        (opening, 1002),
      ]);
    });

    final meals = opening.withCategory('c1');

    test('a category in the default order is a random listing of its own: '
        'a seed for its pages, a new one on a refresh and on another '
        'category (2026-12-19)', () async {
      source.pages[(meals, 0)] = HomeOfferPage(
        [_product('m1'), _product('m2')],
        nextOffset: 2,
        total: 3,
      );
      source.pages[(meals, 2)] = HomeOfferPage([_product('m3')], total: 3);
      final drinks = opening.withCategory('c2');
      source.pages[(drinks, 0)] = HomeOfferPage([_product('d1')]);
      await store.open();

      await store.show(meals);
      await store.loadMore();
      await store.refresh();
      await store.show(drinks);
      await store.show(meals);

      expect(source.asked.map((ask) => (ask.$1, ask.$2, ask.$3)), [
        (opening, 0, 1000),
        (meals, 0, 1001),
        (meals, 2, 1001),
        (meals, 0, 1002),
        (drinks, 0, 1003),
        (meals, 0, 1004),
      ]);
      expect(_ids(store), ['m1', 'm2']);
    });

    test('a category with a search text is random too, and '
        'favourites keep the recommended order', () async {
      await store.open();
      for (final query in [opening.withCategory('c1').withText('قهوة')]) {
        await store.show(query);
        expect(source.asked.last.$3, isNotNull, reason: '$query');
      }
      await store.show(mine);
      expect(source.asked.last.$3, isNull);
    });

    test('is not made for any other state', () async {
      await store.open();
      for (final other in [
        mine,
        discounts,
        opening.withOrder(StoreOrder.highestPoints),
      ]) {
        await store.show(other);
        expect(source.asked.last.$1, other);
        expect(source.asked.last.$3, isNull, reason: '$other');
      }
      expect(made, 1, reason: 'only the opening list made one');
    });

    test('a first page that failed asks again with the same seed', () async {
      source.offline = true;
      await store.open();
      expect(store.failed, isTrue);

      source.offline = false;
      await store.loadMore();

      expect(source.asked.map((ask) => ask.$3), [1000, 1000]);
      expect(_ids(store), ['a', 'b']);
      expect(made, 1);
    });

    test(
      'a controller for another list (a partner page) asks no seed',
      () async {
        final partner = controller(randomOpening: false);
        await partner.open();
        await partner.loadMore();
        await partner.refresh();

        expect(source.asked.every((ask) => ask.$3 == null), isTrue);
        expect(made, 0);
      },
    );
  });

  group('leaving and coming back', () {
    test(
      'within five seconds the very same list stays, asking nothing',
      () async {
        await store.open();
        store.leave();
        away(const Duration(seconds: 5));
        await store.resume();

        expect(source.asked, [(opening, 0, 1000)]);
        expect(_ids(store), ['a', 'b']);
        expect(made, 1);
      },
    );

    test('and its next page keeps the seed it had', () async {
      await store.open();
      store.leave();
      away(const Duration(seconds: 2));
      await store.resume();
      await store.loadMore();

      expect(source.asked.last, (opening, 2, 1000));
      expect(made, 1);
    });

    test(
      'the kept opening list keeps its seed while the member searches',
      () async {
        await store.open();
        await store.show(coffee);
        store.leave();
        away(const Duration(seconds: 1));
        await store.resume();

        expect(_ids(store), ['a', 'b'], reason: 'the same list, not asked');
        expect(source.asked.length, 2);
        await store.loadMore();
        expect(source.asked.last, (opening, 2, 1000));
        expect(_ids(store), ['a', 'b', 'c', 'd']);
        expect(made, 2, reason: 'the search had its own seed');
      },
    );

    test(
      'after more than five seconds the list starts again, new seed',
      () async {
        await store.open();
        await store.loadMore();
        store.leave();
        away(const Duration(seconds: 5, milliseconds: 1));
        source.pages[(opening, 0)] = HomeOfferPage([_product('fresh')]);

        await store.resume();

        expect(source.asked.last, (opening, 0, 1001));
        expect(_ids(store), ['fresh']);
      },
    );

    test(
      'with no opening list held (Home asked first) it is asked, new seed',
      () async {
        // Home's request came first: the opening list never arrived.
        final late = source.hold(opening, 0);
        final opened = store.open();
        await Future<void>.delayed(Duration.zero);
        await store.show(discounts);
        late.complete();
        await opened;
        store.leave();
        away(const Duration(seconds: 1));

        await store.resume();

        expect(source.asked.last, (opening, 0, 1001));
      },
    );

    test('what is shown stays until the new first page arrives', () async {
      await store.open();
      await store.loadMore();
      store.leave();
      away(const Duration(minutes: 1));
      final late = source.hold(opening, 0);
      source.pages[(opening, 0)] = HomeOfferPage([_product('fresh')]);

      final back = store.resume();
      await Future<void>.delayed(Duration.zero);

      expect(store.loading, isTrue);
      expect(store.refreshing, isTrue);
      expect(store.waitingForFirstPage, isFalse, reason: 'no skeleton');
      expect(_ids(store), ['a', 'b', 'c', 'd'], reason: 'the list on screen');

      late.complete();
      await back;

      expect(_ids(store), ['fresh']);
      expect(store.loading, isFalse);
      expect(store.refreshing, isFalse);
    });

    test('a failed re-ask leaves what is shown, and the seed it had', () async {
      await store.open();
      store.leave();
      away(const Duration(minutes: 1));
      source.offline = true;

      await store.resume();

      expect(_ids(store), ['a', 'b']);
      expect(store.failed, isFalse);
      expect(store.loading, isFalse);
      expect(store.refreshing, isFalse);
      source.offline = false;
      await store.loadMore();
      expect(source.asked.last, (opening, 2, 1000));
      expect(_ids(store), ['a', 'b', 'c', 'd']);
    });

    test(
      'a request for more while the list is asked again is not made',
      () async {
        await store.open();
        store.leave();
        away(const Duration(minutes: 1));
        final late = source.hold(opening, 0);
        final back = store.resume();
        await Future<void>.delayed(Duration.zero);

        await store.loadMore();
        expect(source.asked.length, 2, reason: 'only the new first page');

        late.complete();
        await back;
      },
    );

    test(
      'a search made while the list is asked again drops that answer',
      () async {
        await store.open();
        store.leave();
        away(const Duration(minutes: 1));
        final late = source.hold(opening, 0);
        final back = store.resume();
        await Future<void>.delayed(Duration.zero);

        await store.show(coffee);
        late.complete();
        await back;

        expect(store.query, coffee);
        expect(_ids(store), ['x']);
      },
    );
  });

  group('a server that does not know the random order', () {
    test('answers the first page again as today, and says nothing', () async {
      source.oldServer = true;

      await store.open();

      expect(source.asked, [(opening, 0, 1000), (opening, 0, null)]);
      expect(_ids(store), ['a', 'b']);
      expect(store.failed, isFalse);
      expect(store.loading, isFalse);
    });

    test(
      'is remembered: the next listings and pages never ask RANDOM again',
      () async {
        source.oldServer = true;
        await store.open();
        await store.loadMore();
        await store.refresh();
        await store.show(coffee);
        await store.show(opening);

        expect(
          source.asked.where((ask) => ask.$3 != null).length,
          1,
          reason: 'the one that found out',
        );
        expect(source.asked.skip(2).every((ask) => ask.$3 == null), isTrue);
        expect(made, 1);
        expect(_ids(store), ['a', 'b']);
      },
    );

    test('the listing it fell back to pages without a seed', () async {
      source.oldServer = true;
      await store.open();
      await store.loadMore();

      expect(source.asked.last, (opening, 2, null));
      expect(_ids(store), ['a', 'b', 'c', 'd']);
    });

    test('a refused search falls back alone: the next listing without a text '
        'asks RANDOM again', () async {
      source.refusesSeededText = true;
      await store.open();
      await store.show(coffee);
      await store.show(opening);

      expect(source.asked, [
        (opening, 0, 1000),
        (coffee, 0, 1001),
        (coffee, 0, null),
        (opening, 0, 1002),
      ]);
      expect(store.failed, isFalse);
    });

    test(
      'any other failure is not that: it fails, and asks RANDOM again',
      () async {
        source.failRandom = StateError('boom');
        await store.open();

        expect(store.failed, isTrue);
        expect(_ids(store), isEmpty);
        expect(source.asked, [
          (opening, 0, 1000),
        ], reason: 'no fallback request');

        source.failRandom = null;
        await store.loadMore();
        expect(source.asked.last, (opening, 0, 1000));
        expect(_ids(store), ['a', 'b']);
      },
    );

    test(
      'a later page that is refused is a failure, not a mixed list',
      () async {
        await store.open();
        source.oldServer = true;

        await store.loadMore();

        expect(store.failed, isTrue);
        expect(_ids(store), ['a', 'b']);
        expect(source.asked.length, 2, reason: 'no request without the seed');
      },
    );

    test(
      'a first page that fails after the fallback also fails as before',
      () async {
        source.oldServer = true;
        source.pages.remove((opening, 0));
        final failing = _FailingPlain(source);
        store = StoreProductsController(
          source: failing,
          clock: () => now,
          randomSeed: makeSeed,
        );
        addTearDown(store.dispose);

        await store.open();

        expect(store.failed, isTrue);
        expect(failing.asked.length, 2);
      },
    );
  });
}

/// The old server that is also offline for the plain request.
class _FailingPlain implements StoreProductsSource {
  _FailingPlain(this.inner);
  final _Source inner;
  final asked = <int?>[];

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    asked.add(seed);
    if (seed != null) throw const StoreRandomUnsupported();
    throw StateError('offline');
  }

  @override
  Future<List<StoreCategory>> categories() async => const [];
}
