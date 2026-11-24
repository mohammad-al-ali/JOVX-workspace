import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_admin_screen.dart';

class _Repository implements AdminRepository {
  final calls = <String>[];
  @override
  Future<Map<String, dynamic>> groceryOverview() async => {'store': {'active': true, 'accepts_orders': false}};
  @override
  Future<Map<String, dynamic>> groceryProducts([String query = '']) async => {
    'categories': [{'id': 'category', 'name_ar': 'معجنات'}],
    'rows': [
      {'id': 'bread', 'name_ar': 'خبز سياحي', 'sku': 'BREAD', 'unit_code': 'bundle',
        'sale_type': 'piece', 'status': 'active', 'list_price_syp': 1600000},
      {'id': 'juice', 'name_ar': 'عصير', 'sku': 'JUICE', 'unit_code': 'bottle',
        'sale_type': 'piece', 'status': 'draft'},
    ],
  };
  @override
  Future<Map<String, dynamic>> groceryInventory() async => {
    'rows': [{'product_id': 'bread', 'on_hand_quantity': 10, 'reserved_quantity': 2}],
    'lots': [{'id': 'lot', 'product_id': 'bread', 'on_hand_quantity': 10,
      'reserved_quantity': 2, 'expiry_date': '2020-01-01'}],
  };
  @override
  Future<Map<String, dynamic>> groceryWeeklyRegister({String? weekStart, String kind = 'all', int offset = 0}) async => {};
  @override
  Future<Map<String, dynamic>> grocerySuppliers() async {
    calls.add('suppliers');
    return {'rows': []};
  }
  @override
  Future<Map<String, dynamic>> groceryPurchases() async {
    calls.add('purchases');
    return {'rows': []};
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('legacy inventory link opens stock register with three agreed sections', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: GroceryAdminScreen(
      repository: _Repository(), initialTabIndex: 2,
    ))));
    await tester.pumpAndSettle();
    expect(find.byType(Tab), findsNWidgets(3));
    expect(find.text('سجل دكان الحارة'), findsOneWidget);
    expect(find.text('خبز سياحي'), findsOneWidget);
    await tester.ensureVisible(find.text('خبز سياحي'));
    await tester.tap(find.text('خبز سياحي'));
    await tester.pumpAndSettle();
    expect(find.text('إضافة كمية'), findsOneWidget);
    expect(find.text('تعديل الكمية'), findsOneWidget);
    expect(find.textContaining('منتهية الصلاحية'), findsNWidgets(2));
    expect(find.byTooltip('حذف استلام مسجل بالخطأ'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'عصير');
    await tester.pumpAndSettle();
    expect(find.text('خبز سياحي'), findsNothing);
    expect(find.text('عصير', findRichText: false).evaluate()
        .where((element) => element.widget is Text), hasLength(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('settings contain phone and address without supplier or purchasing tabs', (tester) async {
    final repo = _Repository();
    await tester.pumpWidget(MaterialApp(home: GroceryManagementScreen(
      repository: repo,
    )));
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('واتساب الأرشفة'), findsOneWidget);
    expect(find.text('عنوان الدكان'), findsOneWidget);
    expect(find.text('الموردون'), findsNothing);
    expect(repo.calls, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
