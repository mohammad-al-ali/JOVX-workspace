import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Home V3 keeps discovery, rewards and ad hierarchy compact', () {
    final home = File('lib/features/home/presentation/home_screen.dart').readAsStringSync();
    final widgets = File('lib/features/home/presentation/home_v3_widgets.dart').readAsStringSync();
    final ads = File('lib/features/ads/presentation/ad_widgets.dart').readAsStringSync();

    expect(home, contains('HomeV3Header('));
    expect(home, contains('HomeV3DiscoveryStrip('));
    expect(widgets, contains('class HomeV3DiscoveryStrip'));
    expect(home, contains('DailyRewardHomeCard('));
    expect(home, isNot(contains("placement: 'home_spotlight'")));
    expect(File('lib/features/home/presentation/home_discounts_section.dart').readAsStringSync(), contains("'أكبر الخصومات'"));
    expect(ads, contains('maxLines: 2'));
  });
}

