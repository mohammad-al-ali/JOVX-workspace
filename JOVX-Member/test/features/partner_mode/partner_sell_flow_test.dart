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

/// Stands in for the camera: [read] is what it does with a code in front of it.
class FakeCamera {
  bool Function(String code) read = (_) => false;

  Widget build(bool Function(String code) onCode, String? notice, Widget footer) {
    read = onCode;
    return Column(key: const Key('camera'), children: [if (notice != null) Text(notice), footer]);
  }
}

void main() {
  late FakeCamera camera;
  setUp(() => camera = FakeCamera());

  Future<void> typeCode(WidgetTester tester, String code) async {
    await tester.tap(find.byKey(const Key('sell-type')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('sell-code')), code);
    await tester.pump();
    await tester.tap(find.byKey(const Key('sell-continue')));
    await tester.pumpAndSettle();
  }

  group('the sell flow, screen by screen', () {
    Future<FakePartnerSales> open(WidgetTester tester, {FakePartnerSales? repo}) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final fake = repo ?? FakePartnerSales();
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: PartnerSellScreen(repository: fake, camera: camera.build),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return fake;
    }

    testWidgets('type the code, sell a product, see the server\'s receipt', (tester) async {
      final repo = await open(tester);
      expect(find.byKey(const Key('sell-code')), findsNothing, reason: 'the camera comes first');
      await typeCode(tester, 'JX2.CODE');

      expect(find.byKey(const Key('invoice-member')), findsOneWidget);
      expect(find.byKey(const Key('invoice-submit')).evaluate().isNotEmpty, isTrue);
      await tester.tap(find.byKey(const ValueKey('add-p1')));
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

    testWidgets('the sale opens on the camera, and a new sale goes straight back to it', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = FakePartnerSales();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: PartnerSellScreen(repository: repo, camera: camera.build),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('camera')), findsOneWidget, reason: 'no page before the camera');
      expect(camera.read('JX2.CODE'), isTrue);
      expect(camera.read('JX2.CODE'), isFalse, reason: 'the same card is read once');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invoice-member')), findsOneWidget);
      expect(find.byKey(const Key('camera'), skipOffstage: false), findsNothing, reason: 'the camera is off');

      await tester.tap(find.byKey(const ValueKey('add-p1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('invoice-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-sale')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('receipt-new-sale')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('camera')), findsOneWidget);
      expect(camera.read('JX2.CODE'), isFalse, reason: 'the card just sold to is still in front of the camera');
      expect(camera.read('JX2.NEXT'), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invoice-member')), findsOneWidget);
      expect(repo.sold, hasLength(1));
    });

    testWidgets('done on the receipt leaves the sale altogether', (tester) async {
      await open(tester);
      await typeCode(tester, 'JX2.CODE');
      await tester.tap(find.byKey(const ValueKey('add-p1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('invoice-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-sale')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('receipt-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('receipt-net')), findsNothing);
      expect(find.byKey(const Key('camera')), findsNothing);
    });

    testWidgets('a refused scan stays on the camera with the Arabic reason', (tester) async {
      await open(tester, repo: FakePartnerSales(scanError: JovxApiException('MEMBERSHIP_EXPIRED', status: 409)));
      await typeCode(tester, '123');
      expect(find.byKey(const Key('camera')), findsOneWidget);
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
      expect(find.byKey(const Key('camera')), findsNothing);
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
