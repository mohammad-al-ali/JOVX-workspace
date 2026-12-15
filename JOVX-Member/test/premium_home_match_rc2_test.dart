import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'premium navigation names the four tabs and the watch-and-earn button',
    () {
      final source = File(
        'lib/core/widgets/jovx_premium_bottom_nav.dart',
      ).readAsStringSync();
      for (final label in ['الرئيسية', 'الشركاء', 'المتجر', 'بطاقتي']) {
        expect(source, contains(label));
      }
      // The fifth button's label lives in the strings file.
      expect(source, contains('JovxShellStrings.watchEarnLabel'));
    },
  );
}
