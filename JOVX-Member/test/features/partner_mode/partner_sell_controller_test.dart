import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_sales_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart' show JovxApiException;
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_sales_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_sell_controller.dart';

import '../../support/fake_partner_home.dart';

void main() {
  group('PartnerSellStartController', () {
    test('picks the first active store and reads the member by the typed code', () async {
      final repo = FakePartnerSales();
      final c = PartnerSellStartController(repository: repo);
      await c.load();
      expect(c.storeId, 's1');
      final scan = await c.scan('  JX2.ABC  ');
      expect(scan!.memberName, 'عضو التجربة');
      expect(repo.requests, ['scan:s1:JX2.ABC'], reason: 'the code is trimmed and sent with the store');
      c.dispose();
    });

    test('a refused scan shows the server\'s answer in Arabic', () async {
      final repo = FakePartnerSales(scanError: JovxApiException('MEMBER_SCAN_INVALID'));
      final c = PartnerSellStartController(repository: repo);
      await c.load();
      expect(await c.scan('x'), isNull);
      expect(c.error, JovxPartnerSalesStrings.errors['MEMBER_SCAN_INVALID']);
      c.dispose();
    });

    test('an empty code asks nothing', () async {
      final repo = FakePartnerSales();
      final c = PartnerSellStartController(repository: repo);
      await c.load();
      expect(await c.scan('   '), isNull);
      expect(repo.requests, isEmpty);
      c.dispose();
    });
  });

  group('PartnerInvoiceController', () {
    Future<(PartnerInvoiceController, FakePartnerSales)> make({bool products = true, bool free = true}) async {
      final repo = FakePartnerSales();
      final scan = await repo.scan(storeId: 's1', code: 'c');
      final c = PartnerInvoiceController(
        repository: repo,
        scan: scan,
        canSellProducts: products,
        canSellFree: free,
      );
      await c.loadProducts();
      return (c, repo);
    }

    test('products: the cart sums the server\'s member prices and sends only ids and quantities', () async {
      final (c, repo) = await make();
      expect(c.canSubmit, isFalse);
      c.change(c.products!.first, 2);
      expect(c.approxNet, 1800);
      expect(c.canSubmit, isTrue);
      final receipt = await c.submit();
      expect(receipt!.id, 'sale-1');
      expect(repo.sold.single['quantities'], {'p1': 2});
      c.dispose();
    });

    test('a quantity beyond the counted stock is allowed and flagged, never below zero', () async {
      final (c, _) = await make();
      final coffee = c.products!.first;
      c.change(coffee, 3);
      expect(c.aboveStock(coffee), isFalse);
      c.change(coffee, 1);
      expect(c.quantities['p1'], 4);
      expect(c.aboveStock(coffee), isTrue);
      c.change(coffee, -10);
      expect(c.quantities['p1'], 0);
      c.dispose();
    });

    test('the member\'s cart is chosen already, and what is gone is listed, not sold', () async {
      final repo = FakePartnerSales()
        ..cart = const [
          PartnerCartLine(productId: 'p2', name: 'شاي', quantity: 2, available: true),
          PartnerCartLine(productId: 'gone', name: 'قديم', quantity: 1, available: false),
        ];
      final scan = await repo.scan(storeId: 's1', code: 'c');
      final c = PartnerInvoiceController(repository: repo, scan: scan, canSellProducts: true, canSellFree: true);
      await c.loadProducts();
      expect(c.quantities, {'p2': 2});
      expect(c.requested('p2'), 2);
      expect([for (final p in c.visibleProducts) p.id], ['p2', 'p1'], reason: 'what was asked for comes first');
      expect([for (final line in c.unavailable) line.productId], ['gone']);

      c.change(c.visibleProducts.first, -1);
      await c.loadProducts();
      expect(c.quantities['p2'], 1, reason: 'a reload keeps what the seller changed');
      await c.submit();
      expect(repo.sold.single['quantities'], {'p2': 1});
      c.dispose();
    });

    test('a changed price counts in the total, and goes when the product is taken off', () async {
      final (c, _) = await make();
      final coffee = c.products!.first;
      c.change(coffee, 2);
      c.setTerms(coffee, const PartnerProductTerms(memberPrice: 800, points: 50));
      expect(c.approxNet, 1600);
      c.setQuantity(coffee, 0);
      c.change(coffee, 1);
      expect(c.approxNet, coffee.memberPrice);
      c.setTerms(coffee, PartnerProductTerms(memberPrice: coffee.memberPrice, points: coffee.points));
      expect(c.terms, isEmpty, reason: 'the product\'s own price is not a change');
      c.dispose();
    });

    test('the search forgives spelling', () async {
      final (c, _) = await make();
      List<String> shown() => [for (final p in c.visibleProducts) p.id];
      c.search(' قهوه ');
      expect(shown(), ['p1'], reason: 'taa marbuta or haa');
      c.search('شاى');
      expect(shown(), ['p2']);
      c.search('لا شيء');
      expect(shown(), isEmpty);
      c.search('');
      expect(shown(), ['p1', 'p2']);
      c.dispose();
    });

    test('what is chosen goes on top once the seller pauses, and back when emptied', () async {
      final (c, _) = await make();
      List<String> shown() => [for (final p in c.visibleProducts) p.id];
      final tea = c.products!.last;
      c.change(tea, 1);
      expect(shown(), ['p1', 'p2'], reason: 'a quick second press must land on the same product');
      c.change(tea, 1);
      await Future<void>.delayed(PartnerInvoiceController.arrangeDelay * 1.5);
      expect(shown(), ['p2', 'p1']);
      expect(c.quantities['p2'], 2);
      c.change(tea, -2);
      c.arrange();
      expect(shown(), ['p1', 'p2']);
      c.dispose();
    });

    test('products and a service make one invoice', () async {
      final (c, repo) = await make();
      c.change(c.products!.first, 1);
      c.addFreeLine(const PartnerFreeLine(name: 'تركيب', gross: 100000));
      expect(c.approxNet, 900 + 95000, reason: 'a display only: the line less the minimum 5%');
      await c.submit();
      expect(repo.sold.single['quantities'], {'p1': 1});
      expect((repo.sold.single['freeLines'] as List<PartnerFreeLine>).single.name, 'تركيب');
      c.dispose();
    });

    test('a service alone can be sold, and removing it leaves nothing to send', () async {
      final (c, _) = await make(products: false);
      expect(c.canSubmit, isFalse);
      c.addFreeLine(const PartnerFreeLine(name: 'تركيب', gross: 500, discountPercent: 10, points: 30));
      expect(c.canSubmit, isTrue);
      expect(c.approxNet, 450);
      c.removeFreeLine(0);
      expect(c.canSubmit, isFalse);
      c.dispose();
    });

    test('a refused sale shows the server\'s answer and the same request id is reused on retry', () async {
      final repo = FakePartnerSales(sellError: JovxApiException('INSUFFICIENT_WALLET_BALANCE', status: 409));
      final scan = await repo.scan(storeId: 's1', code: 'c');
      final c = PartnerInvoiceController(repository: repo, scan: scan, canSellProducts: true, canSellFree: false);
      await c.loadProducts();
      c.change(c.products!.first, 1);
      final id = c.requestId;
      expect(await c.submit(), isNull);
      expect(c.error, JovxPartnerSalesStrings.errors['INSUFFICIENT_WALLET_BALANCE']);
      repo.sellError = null;
      await c.submit();
      expect(repo.sold.single['requestId'], id, reason: 'one invoice, one request id: no double sale');
      c.dispose();
    });
  });

  test('request ids are random v4 uuids', () {
    final a = newSaleRequestId();
    final b = newSaleRequestId();
    expect(a, isNot(b));
    expect(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(a), isTrue);
  });

  test('unknown errors never show raw codes', () {
    expect(partnerSaleErrorText(JovxApiException('SOMETHING_NEW', status: 500)), JovxPartnerSalesStrings.unknownError);
    expect(partnerSaleErrorText(JovxApiException('X', status: 403)), JovxPartnerSalesStrings.forbidden);
  });
}
