import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_stock_adjustment_dialog.dart';

class _Repo implements AdminRepository {
  final calls = <Map<String,dynamic>>[];
  @override
  Future<Map<String,dynamic>> groceryAction(String action, Map<String,dynamic> data) async {
    calls.add({'action':action,...data}); return {'ok':true};
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
void main() {
  testWidgets('return subtracts quantity; reserved amount cannot be submitted', (tester) async {
    final repo = _Repo();
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () => showDialog<bool>(context: context,
        builder: (_) => GroceryStockAdjustmentDialog(repository: repo, productName: 'خبز', lots: [
          {'id':'lot','on_hand_quantity':10,'reserved_quantity':2,'expiry_date':'2030-01-01'},
        ])), child: const Text('فتح')),
    ))));
    await tester.tap(find.text('فتح')); await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1)); await tester.pumpAndSettle();
    await tester.tap(find.text('مرتجع إلى المصدر').last); await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9');
    await tester.tap(find.text('حفظ')); await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);
    expect(find.textContaining('تتجاوز غير المحجوز'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '3');
    await tester.tap(find.text('حفظ')); await tester.pumpAndSettle();
    expect(repo.calls.single['kind'], 'supplier_return');
    expect(repo.calls.single['expected_quantity'], 10);
    expect(repo.calls.single['quantity'], 3);
    expect(repo.calls.single['action'], 'adjust_lot');
    expect(find.byType(GroceryStockAdjustmentDialog), findsNothing);
  });
}
