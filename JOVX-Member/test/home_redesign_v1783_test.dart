import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_redesign_widgets.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_product_rankings.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_models.dart';

StoreProduct product(
  String id, {
  int price = 100,
  int memberPrice = 80,
  int views = 1,
  String status = 'published',
  String? end,
}) => StoreProduct.fromJson({
  'id': id,
  'sellerType': 'partner',
  'price': price,
  'memberPrice': memberPrice,
  'view_count': views,
  'stock': 5,
  'status': status,
  'offerEnd': end,
});
void main() {
  test(
    'discount ranking compares percentages, excludes unpublished and expired',
    () {
      final now = DateTime.utc(2026, 11, 9);
      final items = [
        product('cheap', memberPrice: 50),
        product('expensive', price: 10000, memberPrice: 8000),
        product('hidden', memberPrice: 1, status: 'pending'),
        product('expired', memberPrice: 1, end: '2026-11-08T00:00:00Z'),
      ];
      expect(
        homeRankedProducts(
          items,
          byViews: false,
          views: (p) => 0,
          now: now,
        ).map((p) => p.id),
        ['cheap', 'expensive'],
      );
    },
  );
  test(
    'view ranking uses live acknowledged count, excludes zero, deduplicates',
    () {
      final a = product('a'), b = product('b'), z = product('z');
      final counts = {'a': 50, 'b': 100, 'z': 0};
      expect(
        homeRankedProducts(
          [a, a, z, b],
          byViews: true,
          views: (p) => counts[p.id]!,
        ).map((p) => p.id),
        ['b', 'a'],
      );
    },
  );
  test('daily message changes at Syria midnight, stable through the day', () {
    expect(
      homeDailyMessage(DateTime.utc(2026, 11, 9, 20, 59)),
      isNot(homeDailyMessage(DateTime.utc(2026, 11, 9, 21))),
    );
    expect(
      homeDailyMessage(DateTime.utc(2026, 11, 9, 21)),
      homeDailyMessage(DateTime.utc(2026, 11, 10, 16)),
    );
  });
  for (final settings in [(320.0, 1.0), (320.0, 2.0), (390.0, 1.0)]) {
    testWidgets(
      'nested card fits ${settings.$1} at text scale ${settings.$2}',
      (t) async {
        t.view.physicalSize = Size(settings.$1, 1000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        var savings = 0, points = 0, membership = 0;
        await t.pumpWidget(
          MaterialApp(
            theme: JovxPremiumTheme.light,
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: MediaQueryData(
                  size: Size(settings.$1, 1000),
                  textScaler: TextScaler.linear(settings.$2),
                ),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: HomeNestedValueCard(
                        totalSavings: 1250000,
                        monthSavings: 0,
                        pointsBalance: 1850,
                        daysRemaining: 24,
                        hasActivity: true,
                        loading: false,
                        unavailable: false,
                        stale: false,
                        onSavingsTap: () => savings++,
                        onPointsTap: () => points++,
                        onMembershipTap: () => membership++,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.ensureVisible(find.text('كم وفرت عائلتي؟'));
        await t.tap(find.text('كم وفرت عائلتي؟'));
        await t.ensureVisible(find.text('رصيد نقاطي'));
        await t.tap(find.text('رصيد نقاطي'));
        await t.ensureVisible(find.text('المتبقي من العضوية: 24 يوماً'));
        await t.tap(find.text('المتبقي من العضوية: 24 يوماً'));
        expect([savings, points, membership], [1, 1, 1]);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('unavailable savings shows no fabricated zero', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeNestedValueCard(
            totalSavings: 0,
            monthSavings: 0,
            pointsBalance: 1850,
            daysRemaining: 0,
            hasActivity: false,
            loading: false,
            unavailable: true,
            stale: false,
          ),
        ),
      ),
    );
    expect(find.text('—'), findsOneWidget);
    expect(find.text('تعذر تحديث التوفير'), findsOneWidget);
    expect(find.textContaining('غير مفعلة'), findsOneWidget);
  });
}
