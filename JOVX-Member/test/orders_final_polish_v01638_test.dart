import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('orders history exposes compact release filters', () {
    final source = File(
      'lib/features/store/presentation/store_orders_screen.dart',
    ).readAsStringSync();

    expect(source, contains('enum _OrdersFilter'));
    expect(source, contains("'الكل'"));
    expect(source, contains("'نشطة'"));
    expect(source, contains("'مكتملة'"));
    expect(source, contains("'ملغاة'"));
    expect(source, contains('الأحدث يظهر أولًا'));
  });

  test('only active orders keep expanded tracking in the list', () {
    final source = File(
      'lib/features/store/presentation/store_orders_screen.dart',
    ).readAsStringSync();

    expect(source, contains('if (_isActiveOrder(order))'));
    expect(source, contains('_ActiveOrderCard('));
    expect(source, contains('_CompactOrderCard('));
    expect(source, contains("'طلب نشط'"));
  });

  test('historical orders open a dedicated detail sheet', () {
    final source = File(
      'lib/features/store/presentation/store_orders_screen.dart',
    ).readAsStringSync();

    expect(source, contains('showModalBottomSheet<void>'));
    expect(source, contains('_OrderDetailsSheet('));
    expect(source, contains("'تفاصيل الطلب'"));
    expect(source, contains("'رمز الاستلام من الفرع'"));
    expect(source, contains("'تفاصيل الطلب الملغي'"));
  });
}

