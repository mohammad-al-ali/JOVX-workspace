import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_sales_strings.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_sales_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_invoice_screen.dart';

import '../../support/fake_partner_home.dart';

void main() {
  Future<FakePartnerSales> open(
    WidgetTester tester, {
    bool products = true,
    bool free = true,
    List<PartnerCartLine> cart = const [],
    Size size = const Size(360, 640),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = FakePartnerSales()..cart = cart;
    final scan = await repo.scan(storeId: 's1', code: 'c');
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerInvoiceScreen(repository: repo, scan: scan, canSellProducts: products, canSellFree: free),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  Future<void> tap(WidgetTester tester, Key key) async {
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
  }

  Future<void> addService(WidgetTester tester) async {
    await tap(tester, const Key('free-add'));
    await tester.enterText(find.byKey(const Key('free-name')), 'تركيب');
    await tester.enterText(find.byKey(const Key('free-gross')), '1000');
    await tester.pump();
    await tap(tester, const Key('free-add-confirm'));
  }

  testWidgets('search finds a product, and clearing brings the rest back', (tester) async {
    await open(tester);
    await tester.enterText(find.byKey(const Key('invoice-search')), 'شاي');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('plus-p2')), findsOneWidget);
    expect(find.byKey(const ValueKey('plus-p1')), findsNothing);

    await tester.enterText(find.byKey(const Key('invoice-search')), 'عصير');
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerSalesStrings.noMatch), findsOneWidget);

    await tap(tester, const Key('invoice-search-clear'));
    expect(find.byKey(const ValueKey('plus-p1')), findsOneWidget);
    expect(find.byKey(const ValueKey('plus-p2')), findsOneWidget);
  });

  testWidgets('pressing + twice in the same place adds two', (tester) async {
    await open(tester);
    final plus = tester.getCenter(find.byKey(const ValueKey('plus-p1')));
    await tester.tapAt(plus);
    await tester.pumpAndSettle();
    await tester.tapAt(plus);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p1'))).data, '2');
    expect(find.text(JovxPartnerSalesStrings.pieces(2)), findsOneWidget);
  });

  testWidgets('the review shows only what was chosen, and sells it with the amount on the button', (tester) async {
    final repo = await open(tester);
    await tap(tester, const ValueKey('plus-p1'));
    await addService(tester);
    await tap(tester, const Key('invoice-submit'));

    expect(find.byKey(const Key('invoice-review')), findsOneWidget);
    expect(find.text('تركيب'), findsOneWidget);
    expect(find.byKey(const ValueKey('plus-p2')), findsNothing);
    expect(find.text(JovxPartnerSalesStrings.confirmBody), findsOneWidget);
    expect(repo.sold, isEmpty, reason: 'nothing is sold before the last button');

    await tap(tester, const Key('confirm-sale'));
    expect(repo.sold.single['quantities'], {'p1': 1});
    expect((repo.sold.single['freeLines'] as List<PartnerFreeLine>).single.name, 'تركيب');
  });

  testWidgets('back from the review returns to the products with the choice kept', (tester) async {
    await open(tester);
    await tap(tester, const ValueKey('plus-p1'));
    await tap(tester, const Key('invoice-submit'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invoice-search')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p1'))).data, '1');
  });

  testWidgets('an empty invoice is not reviewed, and emptying it leaves the review', (tester) async {
    await open(tester);
    await tap(tester, const Key('invoice-submit'));
    expect(find.text(JovxPartnerSalesStrings.addFirst), findsOneWidget);
    expect(find.byKey(const Key('invoice-review')), findsNothing);

    await tap(tester, const ValueKey('plus-p1'));
    expect(find.text(JovxPartnerSalesStrings.addFirst), findsNothing);
    await tap(tester, const Key('invoice-submit'));
    await tap(tester, const ValueKey('minus-p1'));
    expect(find.byKey(const Key('invoice-review')), findsNothing);
    expect(find.byKey(const Key('invoice-search')), findsOneWidget);
  });

  testWidgets('the member\'s request has its own filter, with what is gone', (tester) async {
    await open(
      tester,
      cart: const [
        PartnerCartLine(productId: 'p2', name: 'شاي', quantity: 2, available: true),
        PartnerCartLine(productId: 'gone', name: 'قديم', quantity: 1, available: false),
      ],
    );
    await tap(tester, const ValueKey('filter-requested'));
    expect(find.byKey(const ValueKey('gone-gone')), findsOneWidget);
    expect(find.byKey(const ValueKey('asked-p2')), findsOneWidget);
    expect(find.byKey(const ValueKey('plus-p1')), findsNothing);
    await tap(tester, const ValueKey('filter-chosen'));
    expect(find.byKey(const ValueKey('qty-p2')), findsOneWidget);
    expect(find.byKey(const ValueKey('gone-gone')), findsNothing);
  });

  testWidgets('without a request there is no filter for it, and no free button without the right', (tester) async {
    await open(tester, free: false);
    expect(find.byKey(const ValueKey('filter-requested')), findsNothing);
    expect(find.byKey(const Key('free-add')), findsNothing);
  });

  testWidgets('a seller of free amounts only sees no search', (tester) async {
    final repo = await open(tester, products: false);
    expect(find.byKey(const Key('invoice-search')), findsNothing);
    await addService(tester);
    await tap(tester, const Key('invoice-submit'));
    await tap(tester, const Key('confirm-sale'));
    expect((repo.sold.single['freeLines'] as List<PartnerFreeLine>).single.gross, 1000);
  });
}
