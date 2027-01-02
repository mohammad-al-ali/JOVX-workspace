import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_field_strings.dart';
import 'package:jovx_flutter_clean/core/validation/jovx_field_rules.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_sales_strings.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_sales_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_invoice_screen.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_sell_controller.dart'
    show PartnerInvoiceController;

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
          child: PartnerInvoiceScreen(
            repository: repo,
            scan: scan,
            canSellProducts: products,
            canSellFree: free,
            pointsPercent: 2,
          ),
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
    expect(find.byKey(const ValueKey('add-p2')), findsOneWidget);
    expect(find.byKey(const ValueKey('add-p1')), findsNothing);

    await tester.enterText(find.byKey(const Key('invoice-search')), 'عصير');
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerSalesStrings.noMatch), findsOneWidget);

    await tap(tester, const Key('invoice-search-clear'));
    expect(find.byKey(const ValueKey('add-p1')), findsOneWidget);
    expect(find.byKey(const ValueKey('add-p2')), findsOneWidget);
  });

  testWidgets('a seller without prices presses twice in the same place to add two, then it goes on top', (
    tester,
  ) async {
    await open(tester, free: false, size: const Size(390, 1200));
    double top(String id) => tester.getTopLeft(find.byKey(ValueKey('add-$id'))).dy;
    expect(top('p1'), lessThan(top('p2')));
    final tea = tester.getCenter(find.byKey(const ValueKey('add-p2')));
    await tester.tapAt(tea);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tapAt(tea);
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p2'))).data, '2');
    expect(find.byKey(const ValueKey('qty-p1')), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.pump(PartnerInvoiceController.arrangeDelay);
    await tester.pumpAndSettle();
    expect(top('p2'), lessThan(top('p1')));
    expect(find.text(JovxPartnerSalesStrings.pieces(2)), findsOneWidget);

    await tap(tester, const ValueKey('minus-p2'));
    await tap(tester, const ValueKey('minus-p2'));
    await tester.pump(PartnerInvoiceController.arrangeDelay);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(top('p1'), lessThan(top('p2')));
  });

  testWidgets('the box puts a product on the invoice and takes it off, whatever its quantity', (tester) async {
    await open(tester, size: const Size(390, 1200));
    await tap(tester, const ValueKey('check-p1'));
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p1'))).data, '1');
    await tap(tester, const ValueKey('plus-p1'));
    await tap(tester, const ValueKey('plus-p1'));
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p1'))).data, '3');

    await tap(tester, const ValueKey('check-p1'));
    expect(find.byKey(const ValueKey('qty-p1')), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    await tester.tap(find.text(JovxPartnerSalesStrings.undo));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p1'))).data, '3');
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
  });

  testWidgets('pressing a chosen product opens its price, discount and points', (tester) async {
    final repo = await open(tester, size: const Size(390, 1200));
    String field(String key) => tester.widget<TextField>(find.byKey(Key(key))).controller!.text;
    FilledButton save() => tester.widget<FilledButton>(find.byKey(const Key('terms-save')));
    Future<void> type(String key, String text) async {
      await tester.enterText(find.byKey(Key(key)), text);
      await tester.pump();
    }

    await tap(tester, const ValueKey('add-p1'));
    await tap(tester, const ValueKey('plus-p1'));
    await tap(tester, const ValueKey('add-p1'));
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p1'))).data, '2', reason: 'it opened, it did not add');
    expect([field('terms-price'), field('terms-percent'), field('terms-points')], ['900', '10', '20']);

    await type('terms-percent', '25');
    expect(field('terms-price'), '750');
    await type('terms-price', '800');
    expect(field('terms-percent'), '20');

    await type('terms-price', '901');
    expect(save().onPressed, isNull, reason: 'the member was shown 900');
    await type('terms-price', '800');
    await type('terms-points', '19');
    expect(save().onPressed, isNull, reason: 'the member was shown 20 points');
    await type('terms-points', '50');
    await tap(tester, const Key('terms-save'));
    expect(find.byKey(const ValueKey('terms-p1')), findsOneWidget);

    await tap(tester, const Key('invoice-submit'));
    expect(find.textContaining('1,600'), findsWidgets);
    await tap(tester, const Key('confirm-sale'));
    final terms = repo.sold.single['terms']! as Map<String, PartnerProductTerms>;
    expect((terms['p1']!.memberPrice, terms['p1']!.points), (800, 50));
  });

  testWidgets('pressing a service opens everything typed on it, to change it', (tester) async {
    final repo = await open(tester, size: const Size(390, 1200));
    await addService(tester);
    await tap(tester, const ValueKey('free-line-0'));
    expect(tester.widget<TextField>(find.byKey(const Key('free-name'))).controller!.text, 'تركيب');
    await tester.enterText(find.byKey(const Key('free-gross')), '2000');
    await tester.enterText(find.byKey(const Key('free-percent')), '101');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byKey(const Key('free-add-confirm'))).onPressed, isNull);
    // Less than the agreed 5% and 2%: the seller's own choice on a service.
    await tester.enterText(find.byKey(const Key('free-percent')), '1');
    await tester.enterText(find.byKey(const Key('free-points')), '0');
    await tester.pump();
    await tap(tester, const Key('free-add-confirm'));

    await tap(tester, const Key('invoice-submit'));
    await tap(tester, const Key('confirm-sale'));
    final line = (repo.sold.single['freeLines']! as List<PartnerFreeLine>).single;
    expect((line.name, line.gross, line.discountPercent, line.points), ('تركيب', 2000, 1, 0));
  });

  testWidgets('leaving with something chosen asks first, leaving an empty invoice does not', (tester) async {
    await open(tester, size: const Size(390, 1200));
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tap(tester, const ValueKey('add-p1'));
    await back();
    expect(find.text(JovxPartnerSalesStrings.leaveTitle), findsOneWidget);
    await tap(tester, const Key('invoice-stay'));
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p1'))).data, '1');

    await tap(tester, const ValueKey('check-p1'));
    await back();
    expect(find.text(JovxPartnerSalesStrings.leaveTitle), findsNothing);
  });

  testWidgets('typing a free amount fills in the agreed discount, points and what the member pays', (tester) async {
    final repo = await open(tester, size: const Size(390, 1200));
    String field(String key) => tester.widget<TextField>(find.byKey(Key(key))).controller!.text;
    Future<void> gross(String amount) async {
      await tester.enterText(find.byKey(const Key('free-gross')), amount);
      await tester.pump();
    }

    await tap(tester, const Key('free-add'));
    expect(field('free-percent'), '5');
    await gross('1000');
    expect(field('free-points'), '20');
    expect(
      find.descendant(of: find.byKey(const Key('free-net')), matching: find.textContaining('950')),
      findsOneWidget,
    );
    await gross('5000');
    expect(field('free-points'), '100', reason: 'they follow the amount');

    await tap(tester, const Key('free-add-confirm'));
    await tap(tester, const Key('invoice-submit'));
    await tap(tester, const Key('confirm-sale'));
    final line = (repo.sold.single['freeLines']! as List<PartnerFreeLine>).single;
    expect(line.points, isNull, reason: 'untouched points are the server\'s to count');
  });

  testWidgets('a free amount that is missing or far too large is said on its field', (tester) async {
    await open(tester);
    await tap(tester, const Key('free-add'));
    await tap(tester, const Key('free-add-confirm'));
    expect(find.text(JovxFieldStrings.required), findsOneWidget);

    await tester.enterText(find.byKey(const Key('free-gross')), '4134123412341');
    await tester.pumpAndSettle();
    expect(find.text(JovxFieldStrings.atMost(JovxFieldRules.maxAmount)), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('free-points'))).controller!.text, isEmpty);
    expect(tester.widget<FilledButton>(find.byKey(const Key('free-add-confirm'))).onPressed, isNotNull);
    await tap(tester, const Key('free-add-confirm'));
    expect(find.byKey(const Key('free-gross')), findsOneWidget, reason: 'the form stays open');
  });

  testWidgets('points the seller typed stay when the amount changes', (tester) async {
    await open(tester, size: const Size(390, 1200));
    await tap(tester, const Key('free-add'));
    await tester.enterText(find.byKey(const Key('free-points')), '7');
    await tester.enterText(find.byKey(const Key('free-gross')), '5000');
    await tester.pump();
    expect(tester.widget<TextField>(find.byKey(const Key('free-points'))).controller!.text, '7');
  });

  testWidgets('the review shows only what was chosen, and sells it with the amount on the button', (tester) async {
    final repo = await open(tester);
    await tap(tester, const ValueKey('add-p1'));
    await addService(tester);
    await tap(tester, const Key('invoice-submit'));

    expect(find.byKey(const Key('invoice-review')), findsOneWidget);
    expect(find.text('تركيب'), findsOneWidget);
    expect(find.byKey(const ValueKey('add-p2')), findsNothing);
    expect(find.text(JovxPartnerSalesStrings.confirmBody), findsOneWidget);
    expect(repo.sold, isEmpty, reason: 'nothing is sold before the last button');

    await tap(tester, const Key('confirm-sale'));
    expect(repo.sold.single['quantities'], {'p1': 1});
    expect((repo.sold.single['freeLines'] as List<PartnerFreeLine>).single.name, 'تركيب');
  });

  testWidgets('back from the review returns to the products with the choice kept', (tester) async {
    await open(tester);
    await tap(tester, const ValueKey('add-p1'));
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

    await tap(tester, const ValueKey('add-p1'));
    expect(find.text(JovxPartnerSalesStrings.addFirst), findsNothing);
    await tap(tester, const Key('invoice-submit'));
    await tap(tester, const ValueKey('minus-p1'));
    expect(find.byKey(const Key('invoice-review')), findsNothing);
    expect(find.byKey(const Key('invoice-search')), findsOneWidget);
  });

  testWidgets('what the member asked for is on top and chosen already, and what is gone is said', (tester) async {
    await open(
      tester,
      size: const Size(390, 1200),
      cart: const [
        PartnerCartLine(productId: 'p2', name: 'شاي', quantity: 2, available: true),
        PartnerCartLine(productId: 'gone', name: 'قديم', quantity: 1, available: false),
      ],
    );
    expect(find.byKey(const ValueKey('gone-gone')), findsOneWidget);
    expect(find.byKey(const ValueKey('asked-p2')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('qty-p2'))).data, '2');
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('add-p2'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const ValueKey('add-p1'))).dy),
    );
  });

  testWidgets('a seller without the right sees no free button', (tester) async {
    await open(tester, free: false);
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
