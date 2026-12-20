import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/localization/jovx_partner_sales_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/partner_mode/data/api_partner_sales_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_home_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_sales_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_sell_screen.dart';

import '../../support/fake_partner_home.dart';

void main() {
  group('the sell flow, screen by screen', () {
    Future<FakePartnerSales> open(WidgetTester tester, {FakePartnerSales? repo}) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final fake = repo ?? FakePartnerSales();
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: PartnerSellScreen(repository: fake, cameraAvailable: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return fake;
    }

    testWidgets('type the code, sell a product, see the server\'s receipt', (tester) async {
      final repo = await open(tester);
      await tester.enterText(find.byKey(const Key('sell-code')), 'JX2.CODE');
      await tester.tap(find.byKey(const Key('sell-continue')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('invoice-member')), findsOneWidget);
      expect(find.byKey(const Key('invoice-submit')).evaluate().isNotEmpty, isTrue);
      await tester.tap(find.byKey(const ValueKey('plus-p1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('invoice-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-sale')));
      await tester.pumpAndSettle();

      expect(repo.sold.single['quantities'], {'p1': 1});
      expect(find.byKey(const Key('receipt-net')), findsOneWidget);
      expect(find.text(JovxPartnerSalesStrings.justSold), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('receipt-cancel')));
      await tester.tap(find.byKey(const Key('receipt-cancel')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cancel-send')));
      await tester.pumpAndSettle();
      expect(repo.requests.last, 'cancel:sale-1:');
      expect(find.byKey(const Key('receipt-cancel-note')), findsOneWidget);
      expect(find.byKey(const Key('receipt-cancel')), findsNothing, reason: 'one pending request at a time');
    });

    testWidgets('a refused scan stays on the start page with the Arabic reason', (tester) async {
      await open(tester, repo: FakePartnerSales(scanError: JovxApiException('MEMBERSHIP_EXPIRED', status: 409)));
      await tester.enterText(find.byKey(const Key('sell-code')), '123');
      await tester.tap(find.byKey(const Key('sell-continue')));
      await tester.pumpAndSettle();
      expect(find.text(JovxPartnerSalesStrings.errors['MEMBERSHIP_EXPIRED']!), findsOneWidget);
      expect(find.byKey(const Key('invoice-member')), findsNothing);
    });

    testWidgets('an inactive partner cannot start a sale', (tester) async {
      final repo = FakePartnerSales();
      repo.sellContext = const PartnerSellContext(
        partnerName: 'x',
        partnerActive: false,
        minimumDiscountPercent: 5,
        stores: [PartnerSellStore(id: 's1', name: 'م', active: true)],
        canScan: true,
        canSellProducts: true,
        canSellFree: true,
      );
      await open(tester, repo: repo);
      expect(find.text(JovxPartnerSalesStrings.partnerInactive), findsOneWidget);
      expect(find.byKey(const Key('sell-continue')), findsNothing);
    });
  });

  group('the sale as the server returns it', () {
    test('a completed free sale', () {
      final item = itemFromSaleView(
        spring.SaleView(
          id: 'a',
          kind: spring.SaleViewKind.free,
          status: spring.SaleViewStatus.completed,
          grossAmount: 100000,
          discountAmount: 10000,
          netAmount: 90000,
          points: 2000,
          member: const spring.MemberView(name: 'سارة', memberNumber: 'M1'),
        ),
      );
      expect(item.free, isTrue);
      expect(item.cancelled, isFalse);
      expect(item.net, 90000);
      expect(item.points, 2000);
      expect(item.memberName, 'سارة');
      expect(item.cancellation, PartnerCancellationState.none);
    });

    test('a pending cancellation request is carried to the screen', () {
      final item = itemFromSaleView(
        spring.SaleView(
          id: 'b',
          cancellation: const spring.CancellationView(status: spring.CancellationViewStatus.pending),
        ),
      );
      expect(item.cancellation, PartnerCancellationState.pending);
    });
  });
}
