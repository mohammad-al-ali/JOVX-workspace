import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Home V3 final composition markers are present', () {
    final home = File('lib/features/home/presentation/home_screen.dart').readAsStringSync();
    final widgets = File('lib/features/home/presentation/home_v3_widgets.dart').readAsStringSync();

    expect(home, contains('color: JovxColors.softWhite'));
    expect(home, contains('JovxBarOverGreen('));
    expect(home, contains('HomeV3DiscoveryStrip('));
    expect(home, contains('DailyRewardHomeCard('));
    expect(home, isNot(contains("title: 'مختار لك الآن'")));
    expect(widgets, contains('class HomeV3DiscoveryStrip'));
    expect(home, isNot(contains('HomeV2SavingsHero(')));
  });
}

