import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('store premium RC3 keeps real store flow and adds modern interaction layer', () {
    final store = File('lib/features/store/presentation/store_screen.dart').readAsStringSync();
    final widgets = File('lib/features/store/presentation/store_modern_widgets.dart').readAsStringSync();

    expect(store, contains('JovxStoreSearchBar'));
    expect(store, contains('showStoreFilterSheet'));
    expect(store, contains('JovxStoreProductCard'));
    expect(store, contains('JovxV3BrandRow'));
    expect(store, isNot(contains('MyOrdersEntryScreen')), reason: 'sale is at the partner: no orders entry on the Store');
    expect(store, isNot(contains('DukanComingSoonCard')));
    expect(widgets, contains('StoreFilterState'));
    expect(store, contains('StoreProductsController'), reason: 'the list is paged by the server');
    expect(store, isNot(contains('JovxStoreController')), reason: 'no Supabase catalog on the Store tab');
    expect(widgets, contains('JovxStoreSkeletonGrid'));
    expect(
      File('lib/features/store/presentation/jovx_product_card.dart').readAsStringSync(),
      contains('AnimatedScale'),
    );
    expect(
      File('lib/features/store/presentation/store_product_screen.dart').existsSync(),
      isFalse,
      reason: 'a product opens its details sheet; the page with the cart is retired',
    );
  });
}
