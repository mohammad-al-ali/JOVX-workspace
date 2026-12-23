import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_partner_sales_strings.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_sales_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_receipt_screen.dart';

import '../../support/fake_partner_home.dart';

void main() {
  test('the server\'s stock warnings are carried onto the sale', () {
    final item = itemFromSaleView(
      const spring.SaleView(
        id: 's1',
        stockWarnings: [spring.StockWarning(productId: 'p1', name: ' شاورما ', requested: 5, available: 2)],
      ),
    );
    expect(item.stockWarnings.single.name, 'شاورما');
    expect(item.stockWarnings.single.requested, 5);
    expect(item.stockWarnings.single.available, 2);
    expect(itemFromSaleView(const spring.SaleView(id: 's2')).stockWarnings, isEmpty);
  });

  testWidgets('the receipt tells the partner a product was sold beyond its stock', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerReceiptScreen(
            repository: FakePartnerSales(),
            justSold: true,
            sale: const PartnerSaleItem(
              id: 's1',
              memberName: 'سامر',
              storeName: 'متجر',
              net: 1000,
              points: 20,
              cancelled: false,
              createdAt: null,
              stockWarnings: [PartnerStockWarning(name: 'شاورما', requested: 5, available: 0)],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-stock-warning')), findsOneWidget);
    expect(find.text(JovxPartnerSalesStrings.stockWarningLine('شاورما', 5, 0)), findsOneWidget);
  });
}
