import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_tab_freshness.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_directory_controller.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_products_controller.dart';

HomeOffer _product(String id, {bool favorite = false}) => HomeOffer(
  id: id,
  name: 'منتج $id',
  storeName: 'متجر',
  price: 1000,
  memberPrice: 900,
  discountPercent: 10,
  favorite: favorite,
);

class _Source implements StoreProductsSource, StoreFavoritesSource {
  final asked = <(StoreQuery, int)>[];
  final pages = <(StoreQuery, int), HomeOfferPage>{};
  final marked = <(String, bool)>[];
  bool fail = false;

  /// An answer that waits: the next request for this query and offset.
  final holds = <(StoreQuery, int), Completer<void>>{};

  /// A heart change that waits, by product.
  final heartHolds = <String, Completer<void>>{};
  Object? refuseHeart;

  Completer<void> hold(StoreQuery query, int offset) =>
      holds[(query, offset)] = Completer<void>();

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    asked.add((query, offset));
    final wait = holds.remove((query, offset));
    if (wait != null) await wait.future;
    if (fail) throw StateError('offline');
    return pages[(query, offset)] ?? const HomeOfferPage([]);
  }

  @override
  Future<List<StoreCategory>> categories() async => const [
    StoreCategory(id: 'c1', name: 'وجبات'),
  ];

  @override
  Future<void> setFavorite(String productId, {required bool favorite}) async {
    marked.add((productId, favorite));
    final wait = heartHolds.remove(productId);
    if (wait != null) await wait.future;
    final error = refuseHeart;
    if (error != null) throw error;
  }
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

  void away(Duration time) => now = now.add(time);

  setUp(() {
    now = DateTime(2026, 12, 15, 12);
    source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(
        [_product('a'), _product('b')],
        nextOffset: 2,
        total: 3,
      )
      ..pages[(opening, 2)] = HomeOfferPage([_product('c')])
      ..pages[(coffee, 0)] = HomeOfferPage([_product('x')])
      ..pages[(discounts, 0)] = HomeOfferPage([_product('d')])
      ..pages[(mine, 0)] = HomeOfferPage(
        [_product('a', favorite: true), _product('b', favorite: true)],
        nextOffset: 2,
        total: 3,
      )
      ..pages[(mine, 2)] = HomeOfferPage([_product('c', favorite: true)]);
    store = StoreProductsController(source: source, clock: () => now);
    addTearDown(store.dispose);
  });

  test('the time away is the Partners page one, from one constant', () {
    expect(StoreProductsController.staleAfter, jovxTabStaleAfter);
    expect(
      StoreProductsController.staleAfter,
      PartnerDirectoryController.staleAfter,
    );
    expect(jovxTabStaleAfter, const Duration(seconds: 5));
  });

  group('leaving the tab', () {
    test(
      'on the opening list keeps it, pages included, and asks nothing',
      () async {
        await store.open();
        await store.loadMore();
        expect(_ids(store), ['a', 'b', 'c']);
        final asked = source.asked.length;

        store.leave();

        expect(_ids(store), ['a', 'b', 'c']);
        expect(store.query, opening);
        expect(source.asked.length, asked);
      },
    );

    for (final (name, narrowed) in [
      ('a search', coffee),
      ('a category', opening.withCategory('c1')),
      ('the favourites', mine),
      (
        'a stock filter',
        opening.withFilters(inStockOnly: true, order: StoreOrder.recommended),
      ),
      (
        'an order',
        opening.withFilters(inStockOnly: false, order: StoreOrder.highestPoints),
      ),
      ("Home's biggest discounts", discounts),
    ]) {
      test(
        'after $name shows the opening list again, asking nothing',
        () async {
          source.pages[(narrowed, 0)] = HomeOfferPage([_product('n')]);
          await store.open();
          await store.show(narrowed);
          expect(_ids(store), ['n']);
          final asked = source.asked.length;

          store.leave();

          expect(store.query, opening);
          expect(_ids(store), ['a', 'b']);
          expect(store.hasMore, isTrue, reason: 'its next page is still known');
          expect(store.total, 3);
          expect(store.loading, isFalse);
          expect(
            source.asked.length,
            asked,
            reason: 'nothing asked on leaving',
          );
        },
      );
    }

    test('goes on with the next page of the list it went back to', () async {
      await store.open();
      await store.show(coffee);
      store.leave();
      away(const Duration(seconds: 1));
      await store.resume();

      await store.loadMore();
      expect(source.asked.last, (opening, 2));
      expect(_ids(store), ['a', 'b', 'c']);
    });

    test('a second leave changes nothing', () async {
      await store.open();
      await store.show(coffee);
      store.leave();
      final first = _ids(store);
      away(const Duration(seconds: 30));
      store.leave();
      expect(_ids(store), first);
      // The time is counted from the first leave.
      await store.resume();
      expect(source.asked.last, (opening, 0));
      expect(source.asked.length, 3, reason: 'open, coffee, then the return');
    });

    test('loadMore does nothing while the tab is out of sight', () async {
      await store.open();
      store.leave();
      await store.loadMore();
      expect(source.asked, [(opening, 0)]);
      await store.resume();
      await store.loadMore();
      expect(source.asked.last, (opening, 2));
    });
  });

  group('coming back', () {
    test('within five seconds the same results stay, asking nothing', () async {
      await store.open();
      await store.show(coffee);
      store.leave();
      away(const Duration(seconds: 5));
      var notified = 0;
      store.addListener(() => notified++);

      await store.resume();

      expect(_ids(store), ['a', 'b']);
      expect(source.asked, [(opening, 0), (coffee, 0)]);
      expect(store.loading, isFalse);
      expect(notified, 1, reason: 'the page looks again for a next page');
    });

    test('after more than five seconds the list is asked again from its '
        'first page', () async {
      await store.open();
      await store.loadMore();
      await store.show(coffee);
      store.leave();
      away(const Duration(seconds: 5, milliseconds: 1));
      source.pages[(opening, 0)] = HomeOfferPage([_product('fresh')]);

      await store.resume();

      expect(source.asked.last, (opening, 0));
      expect(_ids(store), ['fresh']);
      expect(store.hasMore, isFalse);
    });

    test('on the opening list too, more than five seconds asks again, '
        'five or less does not', () async {
      await store.open();
      store.leave();
      away(const Duration(seconds: 4));
      await store.resume();
      expect(source.asked, [(opening, 0)]);

      store.leave();
      away(const Duration(seconds: 6));
      source.pages[(opening, 0)] = HomeOfferPage([_product('fresh')]);
      await store.resume();
      expect(source.asked, [(opening, 0), (opening, 0)]);
      expect(_ids(store), ['fresh']);
    });

    test('the time is counted from leaving, not from loading', () async {
      await store.open();
      away(const Duration(minutes: 10));
      store.leave();
      away(const Duration(seconds: 2));
      await store.resume();
      expect(source.asked, [(opening, 0)]);
    });

    test('a first page that fails after a long time away keeps the list '
        'the member had', () async {
      await store.open();
      await store.show(coffee);
      store.leave();
      away(const Duration(minutes: 1));
      source.fail = true;

      await store.resume();

      expect(source.asked.last, (opening, 0));
      expect(_ids(store), ['a', 'b']);
      expect(store.failed, isFalse);
      expect(store.loading, isFalse);
    });

    test('with no opening list held, it is asked for even within five '
        'seconds', () async {
      // Home's request came first: the opening list never arrived.
      final late = source.hold(opening, 0);
      final opened = store.open();
      await Future<void>.delayed(Duration.zero);
      await store.show(discounts);
      late.complete();
      await opened;
      expect(_ids(store), ['d']);

      store.leave();

      expect(store.query, opening);
      expect(_ids(store), isEmpty);
      expect(store.hasMore, isFalse, reason: 'nothing is asked while parked');
      expect(store.loading, isFalse);
      expect(source.asked, [(opening, 0), (discounts, 0)]);

      away(const Duration(seconds: 1));
      await store.resume();
      expect(source.asked.last, (opening, 0));
      expect(_ids(store), ['a', 'b']);
    });

    test('resume without a leave does nothing', () async {
      await store.open();
      await store.resume();
      expect(source.asked, [(opening, 0)]);
    });
  });

  group("Home's request", () {
    test('while the page is parked is answered at once and the tab shown '
        'afterwards asks nothing more', () async {
      await store.open();
      store.leave();
      away(const Duration(seconds: 30));

      await store.show(discounts);
      expect(_ids(store), ['d']);
      expect(source.asked.last, (discounts, 0));

      await store.resume();
      expect(store.query, discounts);
      expect(_ids(store), ['d']);
      expect(source.asked.length, 2);
    });

    test(
      'then leaving the tab puts the page back to the opening list',
      () async {
        await store.open();
        store.leave();
        await store.show(discounts);
        await store.resume();
        final asked = source.asked.length;

        store.leave();

        expect(store.query, opening);
        expect(_ids(store), ['a', 'b']);
        expect(source.asked.length, asked);
        away(const Duration(seconds: 2));
        await store.resume();
        expect(source.asked.length, asked, reason: 'back within five seconds');
      },
    );

    test('on the visible page works as before', () async {
      await store.open();
      await store.show(discounts);
      expect(store.query, discounts);
      expect(source.asked.last, (discounts, 0));
    });
  });

  group('what is on its way when the member leaves', () {
    test('a first page of a search is dropped', () async {
      await store.open();
      final late = source.hold(coffee, 0);
      final searching = store.show(coffee);
      await Future<void>.delayed(Duration.zero);
      expect(store.loading, isTrue);

      store.leave();
      expect(store.loading, isFalse);
      expect(store.query, opening);
      expect(store.waitingForFirstPage, isFalse);

      late.complete();
      await searching;
      expect(store.query, opening);
      expect(_ids(store), ['a', 'b'], reason: 'the opening list, untouched');
      expect(store.loading, isFalse);
    });

    test('a next page of a search is dropped, and the opening list can ask '
        'its own', () async {
      source.pages[(coffee, 0)] = HomeOfferPage([_product('x')], nextOffset: 1);
      source.pages[(coffee, 1)] = HomeOfferPage([_product('y')]);
      await store.open();
      await store.show(coffee);
      final late = source.hold(coffee, 1);
      final more = store.loadMore();
      await Future<void>.delayed(Duration.zero);

      store.leave();
      away(const Duration(seconds: 1));
      await store.resume();
      late.complete();
      await more;

      expect(_ids(store), [
        'a',
        'b',
      ], reason: 'y never reaches the opening list');
      expect(store.loading, isFalse);
      await store.loadMore();
      expect(source.asked.last, (opening, 2));
      expect(_ids(store), ['a', 'b', 'c']);
    });

    test(
      'a failing page of a search does not mark the opening list failed',
      () async {
        await store.open();
        final late = source.hold(coffee, 0);
        final searching = store.show(coffee);
        await Future<void>.delayed(Duration.zero);
        store.leave();
        source.fail = true;
        late.complete();
        await searching;
        expect(store.failed, isFalse);
        expect(_ids(store), ['a', 'b']);
      },
    );

    test('a next page of the opening list still reaches that list', () async {
      await store.open();
      final late = source.hold(opening, 2);
      final more = store.loadMore();
      await Future<void>.delayed(Duration.zero);

      store.leave();
      late.complete();
      await more;

      expect(_ids(store), ['a', 'b', 'c']);
      expect(store.query, opening);
    });

    test(
      'the first page of the opening list still reaches that list',
      () async {
        final late = source.hold(opening, 0);
        final opened = store.open();
        await Future<void>.delayed(Duration.zero);

        store.leave();
        expect(store.loading, isTrue, reason: 'the page is already there');
        late.complete();
        await opened;

        expect(_ids(store), ['a', 'b']);
        away(const Duration(seconds: 1));
        await store.resume();
        expect(source.asked, [(opening, 0)]);
      },
    );

    test('a heart removing a favourite does not shorten the list the page '
        'went back to', () async {
      await store.open();
      await store.show(mine);
      expect(_ids(store), ['a', 'b']);
      final slow = source.heartHolds['a'] = Completer<void>();
      final turning = store.toggleFavorite('a');
      await Future<void>.delayed(Duration.zero);
      expect(store.isFavorite('a'), isFalse);

      store.leave();
      slow.complete();
      expect(await turning, isFalse);

      expect(store.query, opening);
      expect(_ids(store), [
        'a',
        'b',
      ], reason: 'only the favourites list loses it');
      expect(store.total, 3);
      expect(store.isFavorite('a'), isFalse, reason: 'the heart kept its turn');
    });

    test('nor the favourites list opened again afterwards', () async {
      await store.open();
      await store.show(mine);
      final slow = source.heartHolds['a'] = Completer<void>();
      final turning = store.toggleFavorite('a');
      await Future<void>.delayed(Duration.zero);
      store.leave();
      away(const Duration(seconds: 1));
      await store.resume();
      await store.show(mine);
      expect(_ids(store), ['a', 'b']);

      slow.complete();
      await turning;

      expect(_ids(store), [
        'a',
        'b',
      ], reason: 'the list was asked for after the visit began');
      expect(store.total, 3);
    });

    test(
      'a heart the server refuses turns back and says so, the list stays',
      () async {
        await store.open();
        await store.show(mine);
        final slow = source.heartHolds['a'] = Completer<void>();
        final turning = store.toggleFavorite('a');
        final failure = expectLater(turning, throwsStateError);
        await Future<void>.delayed(Duration.zero);

        store.leave();
        source.refuseHeart = StateError('offline');
        slow.complete();
        await failure;

        expect(
          store.isFavorite('a'),
          isTrue,
          reason: 'back to what the server has',
        );
        expect(store.query, opening);
        expect(_ids(store), ['a', 'b']);
      },
    );

    test('a heart turned on a narrowed list shows on the opening list the '
        'page goes back to', () async {
      await store.open();
      await store.show(coffee);
      expect(await store.toggleFavorite('a'), isTrue);

      store.leave();

      expect(_ids(store), ['a', 'b']);
      expect(store.isFavorite('a'), isTrue);
    });
  });

  group('what is dropped with the kept list', () {
    test('a refresh drops it: leaving then asks on return', () async {
      await store.open();
      await store.show(coffee);
      await store.refresh();
      store.leave();
      expect(_ids(store), isEmpty);

      away(const Duration(seconds: 1));
      await store.resume();
      expect(source.asked.last, (opening, 0));
      expect(_ids(store), ['a', 'b']);
    });

    test(
      'going back to the opening list by hand asks the server, as before',
      () async {
        await store.open();
        await store.show(coffee);
        await store.show(opening);
        expect(source.asked.last, (opening, 0));
        expect(source.asked.length, 3);
      },
    );

    test(
      'a change of account drops it and the hearts of the old one',
      () async {
        source.pages[(mine, 0)] = HomeOfferPage([
          _product('a', favorite: true),
        ]);
        await store.open();
        await store.show(mine);
        expect(store.isFavorite('a'), isTrue);

        await store.show(opening, accountChanged: true);

        expect(store.isFavorite('a'), isFalse);
        expect(source.asked.last, (opening, 0));
      },
    );
  });
}
