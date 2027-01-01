import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_home_strings.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_stats_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_stats_screen.dart';

import '../../support/fake_partner_home.dart';

PartnerSaleItem _sale(int n, {bool cancelled = false, DateTime? at}) => PartnerSaleItem(
  id: 's$n',
  memberName: 'عضو $n',
  storeName: 'متجر',
  net: 100 * n,
  points: n,
  cancelled: cancelled,
  createdAt: at ?? DateTime.utc(2026, 12, 20, 9),
);

Future<PartnerStatsController> _open(WidgetTester tester, FakePartnerHome repository, {double height = 2000}) async {
  // Tall by default, so the figures and the list are built together.
  tester.view.physicalSize = Size(420, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = PartnerStatsController(repository: repository)..load();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PartnerStatsScreen(controller: controller, onOpenSale: (_) {}, now: () => DateTime.utc(2026, 12, 20, 12)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('choosing a week reads its figures and its sales, and draws its days', (tester) async {
    final repository = FakePartnerHome(recent: [_sale(1)]);
    await _open(tester, repository);
    expect(find.text(JovxPartnerHomeStrings.dailyTitle), findsNothing, reason: 'one day needs no chart');

    await tester.tap(find.byKey(const ValueKey('partner-stats-period-7')));
    await tester.pumpAndSettle();

    expect(repository.summaryCalls, [1, 7]);
    expect(repository.salesFilters.last, (7, null));
    expect(find.text(JovxPartnerHomeStrings.netOf(JovxPartnerHomeStrings.sevenDays)), findsOneWidget);
    expect(find.text(JovxPartnerHomeStrings.dailyTitle), findsOneWidget);
    expect(find.textContaining('20/12 · 900'), findsOneWidget, reason: 'the latest day is read out first');

    await tester.tap(find.byKey(const ValueKey('partner-stats-bar-0')));
    await tester.pump();
    expect(find.textContaining('14/12 · 0'), findsOneWidget);
  });

  testWidgets('the cancelled filter narrows the list only', (tester) async {
    final repository = FakePartnerHome(recent: [_sale(1), _sale(2, cancelled: true)]);
    await _open(tester, repository);

    await tester.tap(find.byKey(const Key('partner-stats-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('partner-stats-status-cancelled')));
    await tester.pumpAndSettle();

    expect(find.text('عضو 1'), findsNothing);
    expect(find.text('عضو 2'), findsOneWidget);
    expect(repository.salesFilters.last, (1, PartnerSaleStatus.cancelled));
    expect(repository.summaryCalls, [1]);
  });

  testWidgets('a filter that matches nothing says so', (tester) async {
    await _open(tester, FakePartnerHome(recent: [_sale(1)]));
    await tester.tap(find.byKey(const Key('partner-stats-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('partner-stats-status-cancelled')));
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerHomeStrings.noMatch), findsOneWidget);
  });

  testWidgets('sales sit under the day they were made', (tester) async {
    await _open(
      tester,
      FakePartnerHome(
        recent: [
          _sale(1),
          // 22:30 UTC on the 18th is already the 19th in Damascus: yesterday.
          _sale(2, at: DateTime.utc(2026, 12, 18, 22, 30)),
          _sale(3, at: DateTime.utc(2026, 12, 10, 9)),
        ],
      ),
    );
    expect(find.text(JovxPartnerHomeStrings.yesterday), findsOneWidget);
    expect(find.text('10/12'), findsOneWidget);
  });

  testWidgets('scrolling down reads the next sales, with no button', (tester) async {
    final repository = FakePartnerHome(recent: [for (var i = 1; i <= 45; i++) _sale(i)]);
    final controller = await _open(tester, repository, height: 800);
    expect(controller.sales.value, hasLength(20));

    await tester.scrollUntilVisible(find.text('عضو 45'), 600, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();

    expect(controller.sales.value, hasLength(45));
    expect(find.byType(TextButton), findsNothing);
  });
}
