import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('home v0.16.4 uses Smart Deal Stack and removes duplicated lower-home blocks', () {
    final source = File(
      'lib/features/home/presentation/home_screen.dart',
    ).readAsStringSync();

    expect(source, isNot(contains("'فرصتك الأقوى الآن'")));
    expect(source, isNot(contains("'أفضل صفقة الآن'")));
    expect(source, contains('HomeV3DiscoveryStrip('));
    expect(source, isNot(contains("'أعلى خصم'")));
    expect(source, isNot(contains('PremiumMetricStrip(')));
    expect(source, isNot(contains('PremiumExploreBanner(')));
    expect(source, isNot(contains("title: 'قريب منك'")));
  });

  test('ad spotlight keeps compact one-line content constraints', () {
    final source = File(
      'lib/features/ads/presentation/ad_widgets.dart',
    ).readAsStringSync();
    expect(source, contains('maxLines: 1'));
    expect(source, contains('TextOverflow.ellipsis'));
  });
}

