import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('premium navigation matches the four-tab member shell', () {
    final source = File(
      'lib/core/widgets/jovx_premium_bottom_nav.dart',
    ).readAsStringSync();
    for (final label in ['الرئيسية', 'الشركاء', 'المتجر', 'بطاقتي']) {
      expect(source, contains(label));
    }
  });
}
