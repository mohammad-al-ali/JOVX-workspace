import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('store flow polish keeps the orders copy; the cart flow is retired', () {
    // A product is bought at the partner's sale point: the old product page,
    // cart and checkout are gone (owner, 2026-12-07).
    for (final retired in const [
      'store_product_screen.dart',
      'store_cart_screen.dart',
      'store_checkout_screen.dart',
      'store_cart_notice.dart',
    ]) {
      expect(
        File('lib/features/store/presentation/$retired').existsSync(),
        isFalse,
        reason: '$retired is retired',
      );
    }
    final orders = File(
      'lib/features/store/presentation/store_orders_screen.dart',
    ).readAsStringSync();
    final store = File(
      'lib/features/store/presentation/store_screen.dart',
    ).readAsStringSync();

    expect(
      File('lib/core/widgets/jovx_dialogs.dart').readAsStringSync(),
      contains("String cancelText = 'رجوع'"),
    );
    expect(orders, contains("cancelText: 'الاحتفاظ بالطلب'"));
    expect(orders, contains('_deliveryAddressLine(order.deliveryAddress)'));
    expect(orders, contains("sub.status != 'cancelled'"));
    expect(orders, contains("order.status != 'cancelled'"));
    expect(orders, contains('IconButton.filledTonal'));
    expect(orders, isNot(contains('الذهاب إلى SIWA')));

    // The Store's words live in the localization layer now.
    final words = File(
      'lib/core/localization/jovx_store_strings.dart',
    ).readAsStringSync();
    expect(store, contains('StoreEmptyCatalogCard'));
    expect(words, contains('ستظهر المنتجات والتصنيفات هنا فور جاهزيتها'));
    expect(words, contains('الخدمات المتاحة مستمرة'));
  });
}

