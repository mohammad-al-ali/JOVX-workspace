import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_sections.dart';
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

StoreSection _section(String partner, {bool favorite = false}) => StoreSection(
  partnerId: partner,
  partnerName: 'شريك $partner',
  tier: null,
  storeIds: ['store-$partner'],
  productCount: 1,
  products: [_product('$partner-1', favorite: favorite)],
);

typedef _Ask = (StoreQuery query, int offset, int? seed);

/// The Store's server: flat pages and sections, every answer can be held, and
/// every request can fail.
class _Source
    implements StoreProductsSource, StoreSectionsSource, StoreFavoritesSource {
  final asked = <_Ask>[];
  final sectionAsks = <int>[];
  final pages = <(StoreQuery, int), HomeOfferPage>{};
  final sectionPages = <(String, int), StoreSectionPage>{};

  /// The held answers, in the order the requests came: each is completed by
  /// the test, with an error or not.
  final waiting = <Completer<void>>[];

  /// Hold the next requests (flat or sections) until the test releases them.
  bool holdNext = false;

  /// Every request fails (after its hold).
  bool offline = false;

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    asked.add((query, offset, seed));
    await _held();
    if (offline) throw StateError('offline');
    return pages[(query, offset)] ?? const HomeOfferPage([]);
  }

  @override
  Future<StoreSectionPage> sections(String categoryId, {int offset = 0}) async {
    sectionAsks.add(offset);
    await _held();
    if (offline) throw StateError('offline');
    return sectionPages[(categoryId, offset)] ?? const StoreSectionPage([]);
  }

  Future<void> _held() async {
    if (!holdNext) return;
    final wait = Completer<void>();
    waiting.add(wait);
    await wait.future;
  }

  @override
  Future<List<StoreCategory>> categories() async => const [];

  @override
  Future<void> setFavorite(String productId, {required bool favorite}) async {}
}

List<String> _ids(StoreProductsController store) => [
  for (final product in store.products) product.id,
];

List<String> _partners(StoreProductsController store) => [
  for (final section in store.sections) section.partnerId,
];

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  const opening = StoreQuery();
  final coffee = opening.withText('قهوة');
  final meals = opening.withCategory('c1');

  late DateTime now;
  late _Source source;
  late StoreProductsController store;
  late int made;

  setUp(() {
    now = DateTime(2026, 12, 15, 12);
    made = 0;
    source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(
        [_product('a', favorite: true), _product('b')],
        nextOffset: 2,
        total: 3,
      )
      ..pages[(opening, 2)] = HomeOfferPage([_product('c')], total: 3)
      ..pages[(coffee, 0)] = HomeOfferPage([_product('x')])
      ..sectionPages[('c1', 0)] = StoreSectionPage([
        _section('g', favorite: true),
        _section('s'),
      ], total: 2);
    store = StoreProductsController(
      source: source,
      clock: () => now,
      randomSeed: () => 1000 + made++,
    );
    addTearDown(store.dispose);
  });

  /// Lets the one held request through, with the page it was set to answer.
  Future<void> release(int index) async {
    source.waiting[index].complete();
    await _settle();
  }

  group('a pull to refresh', () {
    test('keeps the list on screen until the new first page arrives', () async {
      await store.open();
      await store.loadMore();
      source.pages[(opening, 0)] = HomeOfferPage([_product('fresh')]);
      source.holdNext = true;

      final refreshing = store.refresh();
      await _settle();

      expect(store.loading, isTrue);
      expect(store.refreshing, isTrue);
      expect(store.waitingForFirstPage, isFalse, reason: 'no skeleton');
      expect(_ids(store), ['a', 'b', 'c']);

      await release(0);
      await refreshing;

      expect(_ids(store), ['fresh']);
      expect(store.refreshing, isFalse);
      expect(store.loading, isFalse);
    });

    test(
      'gives the opening list a new seed, and its next pages that one',
      () async {
        await store.open();
        await store.refresh();
        await store.loadMore();

        expect(source.asked.map((ask) => ask.$3), [1000, 1001, 1001]);
      },
    );

    test('a failed refresh leaves the list, quietly', () async {
      await store.open();
      source.offline = true;

      await store.refresh();

      expect(_ids(store), ['a', 'b']);
      expect(store.failed, isFalse);
      expect(store.loading, isFalse);
      expect(store.refreshing, isFalse);
      source.offline = false;
      await store.loadMore();
      expect(source.asked.last, (opening, 2, 1000), reason: 'the old seed');
      expect(_ids(store), ['a', 'b', 'c']);
    });

    test(
      'keeps a search list and a category in sections the same way',
      () async {
        await store.open();
        await store.show(coffee);
        source.holdNext = true;
        final refreshing = store.refresh();
        await _settle();
        expect(_ids(store), ['x']);
        expect(store.waitingForFirstPage, isFalse);
        await release(0);
        await refreshing;

        source.holdNext = false;
        await store.show(meals);
        expect(_partners(store), ['g', 's']);
        source.holdNext = true;
        final again = store.refresh();
        await _settle();
        expect(store.showsSections, isTrue);
        expect(_partners(store), ['g', 's'], reason: 'the sections stay');
        expect(store.waitingForFirstPage, isFalse);
        expect(store.refreshing, isTrue);
        await release(1);
        await again;
        expect(_partners(store), ['g', 's']);
      },
    );

    test('the hearts of the old list do not blink off while the new page '
        'is on its way, and are replaced by what the new page says', () async {
      await store.open();
      expect(store.isFavorite('a'), isTrue);
      source.pages[(opening, 0)] = HomeOfferPage([
        _product('a'),
        _product('b', favorite: true),
      ]);
      source.holdNext = true;

      final refreshing = store.refresh();
      await _settle();
      expect(store.isFavorite('a'), isTrue, reason: 'still on screen');
      expect(store.isFavorite('b'), isFalse);

      await release(0);
      await refreshing;

      expect(store.isFavorite('a'), isFalse, reason: 'the server says so now');
      expect(store.isFavorite('b'), isTrue);
    });

    test('a failed refresh leaves the hearts as they were', () async {
      await store.open();
      source.offline = true;
      await store.refresh();
      expect(store.isFavorite('a'), isTrue);
    });

    test('after signing in or out the other account\'s list and hearts go '
        'at once', () async {
      await store.open();
      expect(store.isFavorite('a'), isTrue);
      source.holdNext = true;

      final refreshing = store.refresh(accountChanged: true);
      await _settle();

      expect(
        store.isFavorite('a'),
        isFalse,
        reason: 'not the other account\'s',
      );
      expect(_ids(store), isEmpty, reason: 'nor its list');
      expect(store.waitingForFirstPage, isTrue);
      expect(store.refreshing, isFalse);

      await release(0);
      await refreshing;
      expect(_ids(store), ['a', 'b']);
      expect(
        store.isFavorite('a'),
        isTrue,
        reason: 'as the new account has it',
      );
    });

    test('and when that first page fails nothing of the other account '
        'comes back', () async {
      await store.open();
      source.offline = true;

      await store.refresh(accountChanged: true);

      expect(_ids(store), isEmpty);
      expect(store.failed, isTrue);
      expect(store.isFavorite('a'), isFalse);
    });
  });

  group('asked again twice in a row on a slow network', () {
    Future<void> staleReturn() async {
      store.leave();
      now = now.add(const Duration(minutes: 1));
      await Future<void>.delayed(Duration.zero);
    }

    test('the list that was on screen stays through both, then the new one '
        'replaces it', () async {
      await store.open();
      source.holdNext = true;

      await staleReturn();
      final first = store.resume();
      await _settle();
      expect(_ids(store), ['a', 'b']);

      // Away again before the first answered, then another long return.
      await staleReturn();
      final second = store.resume();
      await _settle();
      expect(_ids(store), ['a', 'b'], reason: 'not the skeleton');
      expect(store.waitingForFirstPage, isFalse);
      expect(store.refreshing, isTrue);

      // The first answer is old news and changes nothing.
      source.pages[(opening, 0)] = HomeOfferPage([_product('fresh')]);
      await release(0);
      await first;
      expect(_ids(store), ['a', 'b']);

      await release(1);
      await second;
      expect(_ids(store), ['fresh']);
      expect(store.refreshing, isFalse);
    });

    test(
      'and when the last one fails the list that was on screen stays',
      () async {
        await store.open();
        source.holdNext = true;
        await staleReturn();
        final first = store.resume();
        await _settle();
        await staleReturn();
        final second = store.resume();
        await _settle();

        source.offline = true;
        await release(0);
        await release(1);
        await first;
        await second;

        expect(_ids(store), ['a', 'b']);
        expect(store.failed, isFalse);
        expect(store.loading, isFalse);
        expect(store.refreshing, isFalse);
      },
    );

    test('two pulls to refresh in a row do the same', () async {
      await store.open();
      source.holdNext = true;
      final first = store.refresh();
      await _settle();
      final second = store.refresh();
      await _settle();

      expect(_ids(store), ['a', 'b']);
      expect(store.waitingForFirstPage, isFalse);

      source.offline = true;
      await release(0);
      await release(1);
      await first;
      await second;
      expect(_ids(store), ['a', 'b']);
      expect(store.failed, isFalse);
    });

    test('a list that never arrived has nothing to keep, as before', () async {
      source.holdNext = true;
      final opened = store.open();
      await _settle();
      final refreshing = store.refresh();
      await _settle();
      expect(_ids(store), isEmpty);
      expect(store.waitingForFirstPage, isTrue);
      await release(0);
      await release(1);
      await opened;
      await refreshing;
      expect(_ids(store), ['a', 'b']);
    });
  });

  group('a page of sections none of which can be shown', () {
    test('does not end the list: the next page is asked, and shown', () async {
      source.sectionPages[('c1', 0)] = const StoreSectionPage(
        [],
        nextOffset: 10,
        total: 12,
      );
      source.sectionPages[('c1', 10)] = StoreSectionPage([
        _section('g'),
      ], total: 12);
      await store.open();
      await store.show(meals);

      expect(store.shownEmpty, isTrue);
      expect(store.hasMore, isTrue);
      expect(store.waitingForFirstPage, isTrue, reason: 'no empty state yet');

      await store.loadMore();

      expect(source.sectionAsks, [0, 10]);
      expect(_partners(store), ['g']);
      expect(store.hasMore, isFalse);
    });

    test('a next page that does not move forward ends the list, so the '
        'page cannot ask for ever', () async {
      source.sectionPages[('c1', 0)] = StoreSectionPage(
        [_section('g')],
        nextOffset: 0,
        total: 9,
      );
      await store.open();
      await store.show(meals);

      expect(store.hasMore, isFalse);
      await store.loadMore();
      expect(source.sectionAsks, [0]);
    });
  });
}
