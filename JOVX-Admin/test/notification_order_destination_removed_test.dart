import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a new notification cannot point to the retired member orders page', () {
    final source = File(
      'lib/features/notifications/notifications_admin_screen.dart',
    ).readAsStringSync();

    // The destinations offered when composing.
    final offered = RegExp(
      r"labelText: 'الوجهة عند الضغط'\),(.*?)\.entries\.map",
      dotAll: true,
    ).firstMatch(source)?.group(1);
    expect(offered, isNotNull);
    expect(offered, isNot(contains("'order'")));
    expect(offered, contains("'store': 'المتجر'"));
    expect(source, isNot(contains("actionValue.text = 'orders'")));

    // Notifications sent before the change keep a readable destination.
    expect(source, contains("'order': 'طلب'"));
  });
}
