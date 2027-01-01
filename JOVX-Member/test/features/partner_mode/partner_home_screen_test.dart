import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_home_strings.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_home_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_home_screen.dart';

import '../../support/fake_partner_home.dart';

PartnerSaleItem _sale(int n) => PartnerSaleItem(
  id: 's$n',
  memberName: 'عضو $n',
  storeName: 'متجر',
  net: 100 * n,
  points: n,
  cancelled: false,
  createdAt: DateTime.utc(2026, 12, 20, 9),
);

final opened = <PartnerSaleItem>[];

Future<PartnerHomeController> _open(WidgetTester tester, FakePartnerHome repository) async {
  final controller = PartnerHomeController(repository: repository)..load();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: PartnerHomeScreen(controller: controller, onOpenSale: opened.add))),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('scrolling down reads the next sales, with no button', (tester) async {
    final repository = FakePartnerHome(recent: [for (var i = 1; i <= 45; i++) _sale(i)]);
    final controller = await _open(tester, repository);
    expect(controller.sales.value, hasLength(20));
    expect(find.byType(TextButton), findsNothing);

    await tester.scrollUntilVisible(find.text('عضو 45'), 400, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();

    expect(controller.sales.value, hasLength(45));
    expect(repository.salesPageCalls, 3);
  });

  testWidgets('a tap on a sale opens it', (tester) async {
    opened.clear();
    await _open(tester, FakePartnerHome(recent: [_sale(1)]));
    await tester.tap(find.text('عضو 1'));
    await tester.pumpAndSettle();
    expect(opened.single.id, 's1');
  });

  testWidgets('the wallet is mentioned only when it runs low', (tester) async {
    await _open(tester, FakePartnerHome(balance: 100, lowThreshold: 200));
    expect(find.text(JovxPartnerHomeStrings.walletLow), findsOneWidget);
    expect(find.text(JovxPartnerHomeStrings.recentEmpty), findsOneWidget);
  });

  testWidgets('a healthy wallet adds nothing to the sales', (tester) async {
    await _open(tester, FakePartnerHome(recent: [_sale(1)]));
    expect(find.text(JovxPartnerHomeStrings.walletLow), findsNothing);
    expect(find.text(JovxPartnerHomeStrings.walletLabel), findsNothing);
  });
}
