import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_sales_strings.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_receipt_screen.dart';

import '../../support/fake_partner_home.dart';

PartnerSaleItem _sale({bool cancelled = false, PartnerCancellationState state = PartnerCancellationState.none}) =>
    PartnerSaleItem(
      id: 's1',
      memberName: 'سامر',
      storeName: 'متجر',
      net: 1000,
      points: 20,
      cancelled: cancelled,
      createdAt: null,
      cancellation: state,
    );

class _Answered extends FakePartnerSales {
  int reads = 0;
  @override
  Future<PartnerSaleItem> receipt(String saleId) async {
    reads++;
    return _sale(cancelled: true, state: PartnerCancellationState.accepted);
  }
}

Future<_Answered> _open(WidgetTester tester, PartnerSaleItem sale) async {
  final repository = _Answered();
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PartnerReceiptScreen(repository: repository, sale: sale),
      ),
    ),
  );
  return repository;
}

void main() {
  testWidgets('a waiting receipt shows the member\'s answer when a push arrives', (tester) async {
    final repository = await _open(tester, _sale(state: PartnerCancellationState.pending));
    expect(find.byKey(const Key('receipt-cancel-note')), findsOneWidget);
    JovxNotificationPushService.instance.incomingRevision.value++;
    await tester.pumpAndSettle();
    expect(repository.reads, 1);
    expect(find.byKey(const Key('receipt-cancel-note')), findsNothing);
    expect(find.text(JovxPartnerSalesStrings.cancelledBadge), findsOneWidget);
  });

  testWidgets('a waiting receipt is read again when the app is back on screen', (tester) async {
    final repository = await _open(tester, _sale(state: PartnerCancellationState.pending));
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(repository.reads, 1);
  });

  testWidgets('a receipt with nothing pending is not read again', (tester) async {
    final repository = await _open(tester, _sale());
    JovxNotificationPushService.instance.incomingRevision.value++;
    await tester.pumpAndSettle();
    expect(repository.reads, 0);
  });
}
