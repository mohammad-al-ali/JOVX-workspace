import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_premium_bottom_nav.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_v3_widgets.dart';

Widget _host({
  required Widget child,
  double width = 320,
  double textScale = 1,
  TextDirection direction = TextDirection.rtl,
}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 760),
        textScaler: TextScaler.linear(textScale),
        padding: const EdgeInsets.only(bottom: 24),
      ),
      child: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('member release polish layout protection', () {
    for (final value in <int>[0, 95000, 1530000, 1689033, 2590000000]) {
      testWidgets('home savings hero does not overflow for $value', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            width: 280,
            textScale: 1.2,
            child: HomeV3ValueHero(
              totalSavings: value,
              monthSavings: value,
              daysRemaining: 180,
              hasActivity: value != 0,
              loading: false,
              unavailable: false,
              stale: false,
              pointsBalance: 9999999,
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('bottom navigation is stable on a narrow RTL screen', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          width: 320,
          textScale: 1.15,
          child: JovxPremiumBottomNav(
            selectedIndex: 2,
            onSelected: (_) {},
            onWatchEarnTap: () {},
          ),
        ),
      );
      expect(find.text('الرئيسية'), findsOneWidget);
      expect(find.text('المتجر'), findsOneWidget);
      expect(find.text('شاهد واربح'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('bottom navigation remains stable in LTR', (tester) async {
      await tester.pumpWidget(
        _host(
          width: 600,
          direction: TextDirection.ltr,
          child: JovxPremiumBottomNav(
            selectedIndex: 3,
            onSelected: (_) {},
            onWatchEarnTap: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
