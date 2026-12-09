import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final source = File(
    'lib/features/notifications/notifications_admin_screen.dart',
  ).readAsStringSync();

  // The destinations offered when composing.
  final offered = RegExp(
    r"labelText: 'الوجهة عند الضغط'\),(.*?)\.entries\.map",
    dotAll: true,
  ).firstMatch(source)?.group(1);

  test('a new notification cannot point to the retired member orders page', () {
    expect(offered, isNotNull);
    expect(offered, isNot(contains("'order'")));
    expect(offered, contains("'store': 'المتجر'"));
    expect(source, isNot(contains("actionValue.text = 'orders'")));

    // Notifications sent before the change keep a readable destination.
    expect(source, contains("'order': 'طلب'"));
  });

  test('a new notification cannot point to one product of the retired Store', () {
    expect(offered, isNotNull);
    expect(offered, isNot(contains("'product'")));
    expect(offered, contains("'store': 'المتجر'"));

    // The picker no longer lists the old Supabase products.
    expect(source, isNot(contains('widget.repository.store()')));
    expect(source, isNot(contains("case 'product'")));

    // Notifications sent before the change keep a readable destination.
    expect(source, contains("'product': 'منتج'"));
  });
}
