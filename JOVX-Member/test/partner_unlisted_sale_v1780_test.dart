import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_product_sale_screen.dart';

class SaleRepository extends PartnerRepository {
  @override
  Future<Map<String, dynamic>> productSalesSnapshot() async => {
    'can_unlisted': true,
    'products': [
      {
        'id': 'item',
        'name': 'منتج أساسي',
        'seller_id': 's',
        'specs': {'partner_reward_points': 2},
        'list_price_syp': 1000,
      },
    ],
    'sellers': [
      {'id': 's', 'partner_id': 'p'},
    ],
    'wallets': [
      {'partner_id': 'p', 'balance_points': 2000},
    ],
    'sales': [
      {
        'confirmed_at': '2026-11-09',
        'net_syp': 5000,
        'partner_product_sales': {
          'quantity': 2,
          'points_per_unit': 0,
          'product_snapshot': {
            'name': 'منتج غير مدرج سابق',
            'sale_type': 'unlisted',
          },
        },
      },
    ],
  };
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  testWidgets(
    'unlisted option keeps catalog products and shows optional zero points',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PartnerProductSaleScreen(repository: SaleRepository()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('منتج أساسي'), findsOneWidget);
      await tester.tap(find.byKey(const Key('unlisted-sale-option')));
      await tester.pumpAndSettle();
      expect(find.text('منتج أساسي'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('unlisted-points')))
            .controller!
            .text,
        '0',
      );
      await tester.enterText(
        find.byKey(const Key('unlisted-name')),
        'منتج يدوي',
      );
      await tester.enterText(find.byKey(const Key('unlisted-price')), '١٢٫٥٠');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('إجمالي السعر: 12.50 SYP'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('إجمالي السعر: 12.50 SYP'), findsOneWidget);
      expect(find.text('إجمالي النقاط: 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('invalid manual entry stops before opening the scanner', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: PartnerProductSaleScreen(repository: SaleRepository())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('unlisted-sale-option')));
    await tester.pumpAndSettle();
    final scan = find.text('مسح بطاقة الزبون');
    await tester.scrollUntilVisible(
      scan,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(scan);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('أدخل اسم المنتج وسعر القطعة الصحيح ونقاطًا من صفر فما فوق.'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('أدخل اسم المنتج وسعر القطعة الصحيح ونقاطًا من صفر فما فوق.'),
      findsOneWidget,
    );
  });
}
