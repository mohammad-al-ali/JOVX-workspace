import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_v3_widgets.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';

void main() {
  test('JOVX Design System v1 exposes official palette', () {
    expect(JovxColors.evergreen, const Color(0xFF0F3D32));
    expect(JovxColors.emerald, const Color(0xFF16C47F));
    expect(JovxColors.warmAccent, const Color(0xFFE4A93A));
    expect(JovxColors.softWhite, const Color(0xFFFAF7F0));
  });

  test('theme maps gold to tertiary brand accent', () {
    final theme = JovxPremiumTheme.light;
    expect(theme.colorScheme.primary, JovxColors.evergreen);
    expect(theme.colorScheme.tertiary, JovxColors.warmAccent);
    expect(theme.scaffoldBackgroundColor, JovxColors.softWhite);
  });

  testWidgets('savings hero keeps the core value story', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        home: const Scaffold(
          body: HomeV3ValueHero(
            totalSavings: 160000, monthSavings: 10000, pointsBalance: 50,
            daysRemaining: 30, hasActivity: true, loading: false,
            unavailable: false, stale: false,
          ),
        ),
      ),
    );

    expect(find.text('${JovxCurrency.formatSyp(160000)} ل.س'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
