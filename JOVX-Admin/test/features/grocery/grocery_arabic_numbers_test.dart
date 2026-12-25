import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_admin_screen.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_whatsapp_card.dart';

class _Repository implements AdminRepository {
  Map<String, dynamic>? product;
  int? bags;
  Map<String, dynamic>? completed;

  @override
  Future<Map<String, dynamic>> groceryProducts([String query = '']) async => {
    'categories': [{'id': 'category', 'name_ar': 'خضار'}],
    'rows': [
      {'id': 'tomato', 'name_ar': 'بندورة', 'sku': 'TOM', 'category_id': 'category', 'unit_code': 'kg',
        'sale_type': 'weight', 'status': 'draft'},
    ],
  };

  @override
  Future<Map<String, dynamic>> groceryOverview() async => const {};

  @override
  Future<Map<String, dynamic>> groceryOrderOperations() async => {
    'store': {'active': true, 'accepts_orders': true},
    'rows': <dynamic>[],
    'active_rows': [
      {'id': 'order', 'order_number': 'DHC-1', 'status': 'picked', 'estimated_total_syp': 10000,
        'created_at': DateTime.now().toUtc().toIso8601String(), 'items': <dynamic>[]},
    ],
  };

  @override
  Future<Map<String, dynamic>> saveGroceryProduct(Map<String, dynamic> data) async {
    product = data;
    return {'product': {'id': 'tomato'}};
  }

  @override
  Future<void> packGroceryOrder(
    String orderId, {
    required int bagsCount,
    required bool qualityChecked,
    required bool coldChainChecked,
    required bool meatSeparated,
    String note = '',
  }) async => bags = bagsCount;

  @override
  Future<Map<String, dynamic>> groceryOrderAction(String action, Map<String, dynamic> data) async {
    completed = data;
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<_Repository> open(WidgetTester tester, {required int tab}) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _Repository();
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: GroceryAdminScreen(repository: repo, initialTabIndex: tab))),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('product numbers typed in Arabic digits are saved as typed, not as the defaults', (tester) async {
    final repo = await open(tester, tab: 1);
    await tester.tap(find.text('بندورة').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'خطوة الكمية'), '٠٫٥');
    await tester.enterText(find.widgetWithText(TextField, 'حد إعادة الطلب'), '٢٠');
    await tester.enterText(find.widgetWithText(TextField, 'سماحية الوزن %'), '1,5');
    await tester.tap(find.byKey(const Key('grocery-product-save')));
    await tester.pump();
    expect(repo.product, isNull, reason: 'an unreadable number is refused, not replaced by 10');

    await tester.enterText(find.widgetWithText(TextField, 'سماحية الوزن %'), '٥');
    await tester.tap(find.byKey(const Key('grocery-product-save')));
    await tester.pumpAndSettle();
    expect(repo.product!['quantity_step'], 0.5);
    expect(repo.product!['reorder_level'], 20);
    expect(repo.product!['weight_tolerance_percent'], 5);
  });

  testWidgets('the bags count typed in Arabic digits is the one sent', (tester) async {
    final repo = await open(tester, tab: 0);
    await tester.tap(find.textContaining('DHC-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('فحص الجودة والتغليف'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'عدد الأكياس'), '٣');
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)),
    );
    await tester.pumpAndSettle();
    expect(repo.bags, 3);
  });

  testWidgets('the delivered weight typed in Arabic digits is the one sent', (tester) async {
    final repo = _Repository();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: GroceryWhatsAppCard(
      repository: repo,
      order: {'id': 'order', 'order_number': 'DHC-1', 'status': 'ready', 'estimated_total_syp': 10000,
        'address_snapshot': {'delivery_channel': 'whatsapp'},
        'items': [{'id': 'item', 'sale_type': 'weight', 'unit_code': 'kg', 'requested_quantity': 2,
          'product_name_snapshot': 'بندورة'}]},
      onRefresh: () async {},
    )))));
    await tester.tap(find.text('تم التسليم'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '١٫٧٥');
    await tester.tap(find.text('حفظ وتم التسليم'));
    await tester.pumpAndSettle();
    expect(repo.completed!['actual_quantities'], {'item': 1.75});
  });
}
