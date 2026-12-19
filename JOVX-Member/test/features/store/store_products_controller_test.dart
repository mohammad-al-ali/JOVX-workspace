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

class _Source implements StoreProductsSource {
  final asked = <(StoreQuery, int)>[];
  final pages = <(StoreQuery, int), HomeOfferPage>{};
  var categoryReads = 0;
  bool fail = false;
  bool failCategories = false;

  /// When set, the next products answer waits for it.
  Completer<void>? hold;

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    asked.add((query, offset));
    final wait = hold;
    hold = null;
    if (wait != null) await wait.future;
    if (fail) throw StateError('offline');
    return pages[(query, offset)] ?? const HomeOfferPage([]);
  }

  @override
  Future<List<StoreCategory>> categories() async {
    categoryReads++;
    if (failCategories) throw StateError('offline');
    return const [StoreCategory(id: 'c1', name: 'وجبات')];
  }
}

List<String> _ids(StoreProductsController store) => [
  for (final product in store.products) product.id,
];

void main() {
  const opening = StoreQuery();

  test(
    'the first visit loads the categories and the first page only',
    () async {
      final source = _Source()
        ..pages[(opening, 0)] = HomeOfferPage([
          _product('a'),
          _product('b'),
        ], nextOffset: 20, total: 45);
      final store = StoreProductsController(source: source);

      await store.open();
      await store.open();

      expect(_ids(store), ['a', 'b']);
      expect(store.hasMore, isTrue);
      expect(store.total, 45);
      expect(store.categories.single.name, 'وجبات');
      expect(source.asked, [
        (opening, 0),
      ], reason: 'a second visit keeps the list');
      expect(source.categoryReads, 1);
    },
  );

  test(
    'the next page continues the list and the end stops the asking',
    () async {
      final source = _Source()
        ..pages[(opening, 0)] = HomeOfferPage([
          _product('a'),
          _product('b'),
        ], nextOffset: 2)
        ..pages[(opening, 2)] = HomeOfferPage([_product('b'), _product('c')]);
      final store = StoreProductsController(source: source);
      await store.open();

      await store.loadMore();
      expect(_ids(store), [
        'a',
        'b',
        'c',
      ], reason: 'a product that moved during the day is not shown twice');
      expect(store.hasMore, isFalse);

      await store.loadMore();
      expect(source.asked.length, 2, reason: 'nothing more to ask for');
    },
  );

  test('one page is asked for at a time', () async {
    final source = _Source()..hold = Completer<void>();
    final wait = source.hold!;
    final store = StoreProductsController(source: source);

    final first = store.open();
    await Future<void>.delayed(Duration.zero);
    expect(store.waitingForFirstPage, isTrue);
    await store.loadMore();
    expect(source.asked.length, 1);

    wait.complete();
    await first;
    expect(store.loading, isFalse);
  });

  test(
    'a page that fails keeps what is shown and can be asked for again',
    () async {
      final source = _Source()
        ..pages[(opening, 0)] = HomeOfferPage([_product('a')], nextOffset: 1)
        ..pages[(opening, 1)] = HomeOfferPage([_product('b')]);
      final store = StoreProductsController(source: source);
      await store.open();

      source.fail = true;
      await store.loadMore();
      expect(store.failed, isTrue);
      expect(_ids(store), ['a']);
      expect(store.hasMore, isTrue);

      source.fail = false;
      await store.loadMore();
      expect(store.failed, isFalse);
      expect(_ids(store), ['a', 'b']);
    },
  );

  test(
    'a new search starts from its first page and drops a late answer',
    () async {
      final coffee = opening.withText(' قهوة ');
      expect(coffee.text, 'قهوة');
      final source = _Source()
        ..pages[(opening, 0)] = HomeOfferPage([_product('old')], nextOffset: 1)
        ..pages[(coffee, 0)] = HomeOfferPage([_product('coffee')]);
      final store = StoreProductsController(source: source);

      source.hold = Completer<void>();
      final late = source.hold!;
      final first = store.open();
      await Future<void>.delayed(Duration.zero);
      await store.show(coffee);
      expect(_ids(store), ['coffee']);

      late.complete();
      await first;
      expect(_ids(store), [
        'coffee',
      ], reason: 'the answer for the earlier query is dropped');
      expect(store.loading, isFalse);

      await store.show(coffee);
      expect(source.asked.length, 2, reason: 'the same query asks nothing');
    },
  );

  test('refresh starts again and asks for the categories once more', () async {
    final source = _Source()
      ..failCategories = true
      ..pages[(opening, 0)] = HomeOfferPage([_product('a')]);
    final store = StoreProductsController(source: source);
    await store.open();
    expect(
      store.categories,
      isEmpty,
      reason: 'the list works without its chips',
    );
    expect(_ids(store), ['a']);

    source.failCategories = false;
    source.pages[(opening, 0)] = HomeOfferPage([_product('z')]);
    await store.refresh();
    await Future<void>.delayed(Duration.zero);
    expect(_ids(store), ['z']);
    expect(store.categories, isNotEmpty);
  });

  test('a query says when it narrows the opening list', () {
    expect(opening.narrowed, isFalse);
    expect(opening.withCategory('c1').narrowed, isTrue);
    expect(
      opening
          .withFilters(inStockOnly: true, order: StoreOrder.recommended)
          .narrowed,
      isTrue,
    );
    expect(
      opening
          .withFilters(inStockOnly: false, order: StoreOrder.highestPoints)
          .narrowed,
      isTrue,
    );
    expect(opening.withCategory('c1').withCategory(null), opening);
  });
}
