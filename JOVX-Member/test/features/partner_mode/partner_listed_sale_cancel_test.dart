import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_sales_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_sell_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_shell.dart';

import '../../support/fake_partner_home.dart';
import '../member_bar/member_bar_harness.dart';

void main() {
  testWidgets('a sale opened from the list later can still be asked to be cancelled', (tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    mockStorage(tester);
    final home = FakePartnerHome(
      recent: [
        PartnerSaleItem(
          id: 's1',
          memberName: 'سامر',
          storeName: 'متجر',
          net: 1000,
          points: 20,
          cancelled: false,
          createdAt: DateTime.utc(2026, 12, 31),
        ),
      ],
    );
    final sales = FakePartnerSales();
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerShell(home: home, sales: sales, notifications: CountingNotificationsRepository()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final readsBefore = home.salesPageCalls;

    await tester.tap(find.text('سامر'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('receipt-cancel')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cancel-send')));
    await tester.pumpAndSettle();

    expect(sales.requests, ['cancel:s1:']);
    expect(find.text(JovxPartnerSalesStrings.cancelPending), findsOneWidget);
    expect(find.byKey(const Key('receipt-cancel')), findsNothing);
    expect(home.salesPageCalls, greaterThan(readsBefore), reason: 'the list behind it is old now');
    await closeApp(tester);
  });

  test('a refused cancellation says why', () {
    for (final code in [
      'CANCEL_WINDOW_CLOSED',
      'CANCEL_ALREADY_PENDING',
      'SALE_ALREADY_CANCELLED',
      'SALE_NOT_YOURS',
      'MEMBER_ACCOUNT_DELETED',
    ]) {
      expect(partnerSaleErrorText(JovxApiException(code)), isNot(JovxPartnerSalesStrings.unknownError), reason: code);
    }
  });
}
