import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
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

  /// When set, the next favourite change waits for it.
  Completer<void>? hold;
  Object? refuse;

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    asked.add((query, offset));
    return pages[(query, offset)] ?? const HomeOfferPage([]);
  }

  @override
  Future<List<StoreCategory>> categories() async => const [];

  @override
  Future<void> setFavorite(String productId, {required bool favorite}) async {
    marked.add((productId, favorite));
    final wait = hold;
    hold = null;
    if (wait != null) await wait.future;
    final error = refuse;
    if (error != null) throw error;
  }
}

class _ListOnly implements StoreProductsSource {
  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async =>
      HomeOfferPage([_product('a', favorite: true)]);

  @override
  Future<List<StoreCategory>> categories() async => const [];
}

List<String> _ids(StoreProductsController store) => [
  for (final product in store.products) product.id,
];

void main() {
  const opening = StoreQuery();
  const mine = StoreQuery(favoritesOnly: true);

  test('the pages say which products are favourites', () async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([
        _product('a', favorite: true),
        _product('b'),
      ], nextOffset: 2)
      ..pages[(opening, 2)] = HomeOfferPage([_product('c', favorite: true)]);
    final store = StoreProductsController(source: source);

    await store.open();
    expect(store.isFavorite('a'), isTrue);
    expect(store.isFavorite('b'), isFalse);
    await store.loadMore();
    expect(store.isFavorite('c'), isTrue);

    // The next read is the truth: a heart removed elsewhere is empty again.
    source.pages[(opening, 0)] = HomeOfferPage([_product('a'), _product('b')]);
    await store.refresh();
    expect(store.isFavorite('a'), isFalse);
    expect(store.isFavorite('c'), isFalse);
  });

  test(
    'a heart turns at once, tells the server and stays when it agrees',
    () async {
      final source = _Source()
        ..pages[(opening, 0)] = HomeOfferPage([_product('a'), _product('b')]);
      final store = StoreProductsController(source: source);
      await store.open();
      var notified = 0;
      store.addListener(() => notified++);

      source.hold = Completer<void>();
      final wait = source.hold!;
      final turning = store.toggleFavorite('a');
      expect(store.isFavorite('a'), isTrue, reason: 'before the answer');
      expect(notified, 1);
      expect(
        await store.toggleFavorite('a'),
        isNull,
        reason: 'a second tap waits for the first',
      );
      wait.complete();
      expect(await turning, isTrue);
      expect(store.isFavorite('a'), isTrue);
      expect(source.marked, [('a', true)]);

      expect(await store.toggleFavorite('a'), isFalse);
      expect(store.isFavorite('a'), isFalse);
      expect(source.marked, [('a', true), ('a', false)]);
      expect(_ids(store), ['a', 'b'], reason: 'the whole Store keeps the card');
    },
  );

  test('a heart the server refuses turns back and the error is told', () async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([_product('a', favorite: true)])
      ..refuse = StateError('offline');
    final store = StoreProductsController(source: source);
    await store.open();

    await expectLater(store.toggleFavorite('a'), throwsStateError);
    expect(store.isFavorite('a'), isTrue);

    source.refuse = null;
    expect(
      await store.toggleFavorite('a'),
      isFalse,
      reason: 'and can be tried again',
    );
  });

  test('a favourite that is dropped leaves the favourites list, and the next '
      'page starts one earlier', () async {
    final source = _Source()
      ..pages[(mine, 0)] = HomeOfferPage([
        _product('a', favorite: true),
        _product('b', favorite: true),
      ], nextOffset: 2, total: 3)
      ..pages[(mine, 1)] = HomeOfferPage([_product('c', favorite: true)]);
    final store = StoreProductsController(source: source);
    await store.show(mine);
    expect(_ids(store), ['a', 'b']);

    expect(await store.toggleFavorite('a'), isFalse);

    expect(_ids(store), ['b']);
    expect(store.total, 2);
    await store.loadMore();
    expect(source.asked.last, (mine, 1), reason: "the server's list moved up");
    expect(_ids(store), ['b', 'c']);
  });

  test(
    'a page that arrives while a heart is changing keeps the choice',
    () async {
      final source = _Source()
        ..pages[(opening, 0)] = HomeOfferPage([_product('a')]);
      final store = StoreProductsController(source: source);
      await store.open();

      source.hold = Completer<void>();
      final wait = source.hold!;
      final turning = store.toggleFavorite('a');
      // The list is read again before the server stored the heart.
      await store.refresh();
      expect(store.isFavorite('a'), isTrue);
      wait.complete();
      expect(await turning, isTrue);
      expect(store.isFavorite('a'), isTrue);
    },
  );

  test('a list whose source marks no favourites has no hearts to turn', () async {
    final store = StoreProductsController(source: _ListOnly());
    await store.open();

    expect(store.favoritesSource, isNull);
    expect(await store.toggleFavorite('a'), isNull);
    expect(store.isFavorite('a'), isTrue, reason: 'what the page said stays');
  });

  test('the favourites narrow the list like any other filter', () {
    expect(mine.narrowed, isTrue);
    expect(mine.withFavoritesOnly(false), opening);
    expect(mine == opening, isFalse);
    expect(
      mine.withText('قهوة').withCategory('c1').withFilters(
        inStockOnly: true,
        order: StoreOrder.highestPoints,
      ).favoritesOnly,
      isTrue,
      reason: 'the other choices keep it',
    );
  });
}
