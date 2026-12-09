import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the cart and orders flow is retired; the Store keeps its copy', () {
    // A product is bought at the partner's sale point: the old product page,
    // cart, checkout and orders are gone (owner, 2026-12-07).
    for (final retired in const [
      'store_product_screen.dart',
      'store_cart_screen.dart',
      'store_checkout_screen.dart',
      'store_cart_notice.dart',
      'store_orders_screen.dart',
      'my_orders_entry_screen.dart',
    ]) {
      expect(
        File('lib/features/store/presentation/$retired').existsSync(),
        isFalse,
        reason: '$retired is retired',
      );
    }
    final store = File(
      'lib/features/store/presentation/store_screen.dart',
    ).readAsStringSync();

    expect(
      File('lib/core/widgets/jovx_dialogs.dart').readAsStringSync(),
      contains("String cancelText = 'رجوع'"),
    );

    // The Store's words live in the localization layer now.
    final words = File(
      'lib/core/localization/jovx_store_strings.dart',
    ).readAsStringSync();
    expect(store, contains('StoreEmptyCatalogCard'));
    expect(words, contains('ستظهر المنتجات والتصنيفات هنا فور جاهزيتها'));
    expect(words, contains('الخدمات المتاحة مستمرة'));
  });
}

