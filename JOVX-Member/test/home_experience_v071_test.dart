import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_v3_widgets.dart';

void main() {
  testWidgets('current home hero displays authoritative savings and opens details', (tester) async {
    var opened = 0;
    await tester.pumpWidget(MaterialApp(theme: JovxPremiumTheme.light,
      home: Scaffold(body: HomeV3ValueHero(
        totalSavings: 160000, monthSavings: 10000, pointsBalance: 50,
        daysRemaining: 30, hasActivity: true, loading: false,
        unavailable: false, stale: false, onSavingsTap: () => opened++,
      )),
    ));
    expect(find.text('${JovxCurrency.formatSyp(160000)} ل.س'), findsOneWidget);
    await tester.tap(find.text('${JovxCurrency.formatSyp(160000)} ل.س'));
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });
}
