import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('V3 identity tokens and Home composition are pinned', () {
    final colors = File('lib/core/design/jovx_colors.dart').readAsStringSync();
    final home = File('lib/features/home/presentation/home_screen.dart').readAsStringSync();
    final widgets = File('lib/features/home/presentation/home_v3_widgets.dart').readAsStringSync();

    expect(colors, contains('0xFF0F3D32'));
    expect(colors, contains('0xFF16C47F'));
    expect(colors, contains('0xFFC9F1E6'));
    expect(colors, contains('0xFFE4A93A'));
    expect(home, contains("import 'home_v3_widgets.dart';"));
    expect(home, contains('JovxBarOverGreen('));
    expect(home, contains('DailyRewardHomeCard('));
    expect(home, isNot(contains('HomeV3OrderStrip(')));
    expect(home, isNot(contains('orderStore.loadOrders')));
    expect(home, isNot(contains("title: 'مختار لك'")));
    expect(widgets, contains("'كم وفّرت عائلتك؟'"));
    expect(widgets, contains("label: 'النقاط'"));
    expect(widgets, contains("label: 'أيام العضوية'"));
    expect(widgets, contains('class _MembershipMetric extends StatelessWidget'));
    expect(home, isNot(contains('HomeV2SavingsHero(')));
  });
}

