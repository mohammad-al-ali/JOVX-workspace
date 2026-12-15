import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/partners/data/partner_products_source.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart'
    as directory;
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';

HomeOffer _product(String id) => HomeOffer(
  id: id,
  name: 'منتج $id',
  storeName: 'متجر',
  price: 1000,
  memberPrice: 900,
  discountPercent: 10,
);

/// One store answering like the server: [pageSize] products from the offset,
/// with the total. Past its end the total is 0, as the server answers for
/// every order but the recommended one.
class _Store implements StoreProductsSource {
  _Store(this.ids, {this.announcesItsEnd = true});
  final List<String> ids;

  /// False for a store whose last full page still names a next one.
  final bool announcesItsEnd;
  static const pageSize = 2;
  final asked = <int>[];

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    asked.add(offset);
    final items = ids.skip(offset).take(pageSize).toList();
    final next = offset + items.length;
    final ended = announcesItsEnd
        ? next >= ids.length
        : items.length < pageSize;
    return HomeOfferPage(
      [for (final id in items) _product(id)],
      nextOffset: items.isEmpty || ended ? null : next,
      total: items.isEmpty ? 0 : ids.length,
    );
  }

  @override
  Future<List<StoreCategory>> categories() async => const [];
}

class _Directory implements directory.PartnerDirectoryRepository {
  _Directory(this.all);
  final List<directory.DirectoryStore> all;
  static const pageSize = 2;
  final asked = <int>[];

  /// The position and filters of every request.
  final positions = <(double?, double?)>[];
  final filtersAsked = <directory.DirectoryFilters>[];
  bool fail = false;

  @override
  Future<directory.DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    directory.DirectoryFilters filters = const directory.DirectoryFilters(),
  }) async {
    asked.add(offset);
    positions.add((latitude, longitude));
    filtersAsked.add(filters);
    if (fail) throw StateError('offline');
    return directory.DirectoryPage(
      all.skip(offset).take(pageSize).toList(),
      total: all.length,
    );
  }

  @override
  Future<List<directory.StoreCategory>> categories() async => const [];

  @override
  Future<directory.DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async => null;
}

PartnerSummary _partner(String id, String name, {List<String> branches = const []}) =>
    PartnerSummary(
      id: id,
      slug: id,
      name: name,
      category: 'الطعام',
      discount: 5,
      imageUrl: '',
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

Future<List<String>> _all(PartnerProductsSource source) async {
  final ids = <String>[];
  int? offset = 0;
  while (offset != null) {
    final page = await source.products(const StoreQuery(), offset: offset);
    ids.addAll([for (final product in page.offers) product.id]);
    offset = page.nextOffset;
  }
  return ids;
}

void main() {
  group('the products of a partner card', () {
    test('one store: its pages and its total as the server sent them', () async {
      final store = _Store(['a', 'b', 'c']);
      final source = PartnerProductsSource([store]);

      final first = await source.products(const StoreQuery());
      expect([for (final p in first.offers) p.id], ['a', 'b']);
      expect(first.nextOffset, 2);
      expect(first.total, 3);

      final second = await source.products(const StoreQuery(), offset: 2);
      expect([for (final p in second.offers) p.id], ['c']);
      expect(second.nextOffset, isNull);
      expect(store.asked, [0, 2]);
    });

    test('several stores follow one another, each in its own order', () async {
      final source = PartnerProductsSource([
        _Store(['a', 'b', 'c']),
        _Store([]),
        _Store(['x', 'y']),
      ]);

      expect(await _all(source), ['a', 'b', 'c', 'x', 'y']);
      final first = await source.products(const StoreQuery());
      expect(
        first.total,
        isNull,
        reason: 'the count of every store is not known from one answer',
      );
    });

    test('a store that ended is not asked again, whatever total it sends', () async {
      final first = _Store(['a', 'b', 'c']);
      final second = _Store(['x', 'y', 'z']);
      final source = PartnerProductsSource([first, second]);

      expect(await _all(source), ['a', 'b', 'c', 'x', 'y', 'z']);
      expect(first.asked, [0, 2]);
      expect(second.asked, [0, 2]);
    });

    test('a store ending on a full page hands over to the next one', () async {
      final first = _Store(['a', 'b'], announcesItsEnd: false);
      final second = _Store(['x', 'y', 'z'], announcesItsEnd: false);
      final source = PartnerProductsSource([first, second, _Store(['q'])]);

      expect(await _all(source), ['a', 'b', 'x', 'y', 'z', 'q']);
      expect(first.asked, [0, 2], reason: 'asked once past its end, then never');
    });

    test('a list read again from its start forgets where the stores ended', () async {
      final source = PartnerProductsSource([
        _Store(['a', 'b', 'c']),
        _Store(['x']),
      ]);

      expect(await _all(source), ['a', 'b', 'c', 'x']);
      expect(await _all(source), ['a', 'b', 'c', 'x']);
    });

    test('nothing in any store ends the list', () async {
      final source = PartnerProductsSource([_Store([]), _Store([])]);
      final page = await source.products(const StoreQuery());
      expect(page.offers, isEmpty);
      expect(page.nextOffset, isNull);
    });
  });

  group("the stores of a partner's page opened without them", () {
    final stores = [
      const directory.DirectoryStore(id: 's1', name: 'متجر s1'),
      const directory.DirectoryStore(id: 's2', name: 'متجر s2'),
      const directory.DirectoryStore(id: 's3', name: 'مطعم الشام'),
    ];

    test('are matched like the partners list, over every page', () async {
      final book = _Directory(stores);
      expect(
        await partnerStoreIds(
          _partner('p1', 'مطعم', branches: ['s1', 's3']),
          book,
        ),
        ['s1', 's3'],
      );
      expect(book.asked, [0, 2]);
      expect(
        await partnerStoreIds(_partner('p9', 'مطعم الشام'), book),
        ['s3'],
        reason: 'a store with the partner name is its store',
      );
    });

    test('are the Spring stores themselves, with the server\'s distance when '
        'the position is given, in the same order and requests', () async {
      final located = [
        const directory.DirectoryStore(
          id: 's1',
          name: 'متجر s1',
          cityName: 'دمشق',
          addressName: 'المزة',
          latitude: 33.5,
          longitude: 36.3,
          distanceMeters: 900,
        ),
        const directory.DirectoryStore(id: 's2', name: 'متجر s2'),
        const directory.DirectoryStore(id: 's3', name: 'مطعم الشام'),
      ];
      final withPosition = _Directory(located);
      final found = await partnerStores(
        _partner('p1', 'مطعم', branches: ['s1', 's2']),
        withPosition,
        latitude: 33.5,
        longitude: 36.3,
      );
      expect(found.map((s) => s.id), ['s1', 's2']);
      expect(found.first.latitude, 33.5);
      expect(found.first.placeLabel, 'دمشق — المزة');
      expect(found.first.distanceMeters, 900);
      expect(withPosition.positions, everyElement((33.5, 36.3)));

      final without = _Directory(located);
      final plain = await partnerStores(
        _partner('p1', 'مطعم', branches: ['s1', 's2']),
        without,
      );
      expect(plain.map((s) => s.id), ['s1', 's2']);
      // The position changes nothing but what is sent along.
      expect(without.asked, withPosition.asked);
      expect(without.filtersAsked, withPosition.filtersAsked);
      expect(without.positions, everyElement((null, null)));
    });

    test('a partner the server does not list has none', () async {
      expect(
        await partnerStoreIds(_partner('p7', 'غير موجود'), _Directory(stores)),
        isEmpty,
      );
    });

    test('a failed read leaves the page without products', () async {
      final book = _Directory(stores)..fail = true;
      expect(await partnerStoreIds(_partner('p1', 'مطعم'), book), isEmpty);
    });
  });
}
