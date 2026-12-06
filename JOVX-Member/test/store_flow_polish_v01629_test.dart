import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('store flow polish keeps checkout logic and improves UX copy', () {
    final product = File(
      'lib/features/store/presentation/store_product_screen.dart',
    ).readAsStringSync();
    final cart = File(
      'lib/features/store/presentation/store_cart_screen.dart',
    ).readAsStringSync();
    final checkout = File(
      'lib/features/store/presentation/store_checkout_screen.dart',
    ).readAsStringSync();
    final orders = File(
      'lib/features/store/presentation/store_orders_screen.dart',
    ).readAsStringSync();
    final store = File(
      'lib/features/store/presentation/store_screen.dart',
    ).readAsStringSync();

    expect(product, contains("StoreBadge('خصم \${product.discountPercent}%'"));
    expect(product, contains("? 'سعر العضو'"));
    expect(product, contains("'توفير \${storeMoney(product.memberSaving)}'"));
    expect(product, contains('FilterQuality.high'));

    expect(cart, contains('سلتك فارغة'));
    expect(cart, contains('العودة للتسوق'));
    expect(checkout, contains("title: 'طريقة الاستلام'"));
    expect(checkout, contains("? 'متاح'"));
    expect(checkout, contains('ادفع عند استلام الطلب.'));
    expect(checkout, contains('ارجع للمتجر واختر ما يناسبك'));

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

