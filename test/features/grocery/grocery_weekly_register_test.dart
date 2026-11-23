import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_weekly_register.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_remove_product_dialog.dart';

class _Repository implements AdminRepository {
  final requests = <Map<String, dynamic>>[];
  String? failure;
  @override
  Future<Map<String, dynamic>> groceryWeeklyRegister({String? weekStart, String kind = 'all', int offset = 0}) async {
    requests.add({'week': weekStart, 'kind': kind, 'offset': offset});
    return {'week_start': weekStart ?? '2026-09-26', 'week_end': '2026-10-02',
      'current_week': weekStart == null || weekStart == '2026-09-26',
      'summary': [{'name_ar': 'خبز', 'opening': 20, 'incoming': 0, 'outgoing': 5, 'closing': 15, 'reserved': 5}],
      'movements': [], 'has_more': false};
  }
  @override
  Future<Map<String, dynamic>> groceryAction(String action, Map<String, dynamic> data) async {
    requests.add({'action': action, ...data});
    if (failure != null) throw AdminApiException(failure!);
    return {'ok': true, 'mode': 'archived'};
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
void main() {
  testWidgets('weekly navigation and movement filters on a narrow screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _Repository();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: GroceryWeeklyRegister(repository: repo, refreshToken: repo),
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الأسبوع السابق'));
    await tester.pumpAndSettle();
    expect(repo.requests.last['week'], '2026-09-19');
    await tester.tap(find.text('حركات الأسبوع'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('حجز طلب'));
    await tester.tap(find.text('حجز طلب'));
    await tester.pumpAndSettle();
    expect(repo.requests.last['kind'], 'reservation');
    expect(repo.requests.last['offset'], 0);
    expect(find.textContaining('لا توجد حركات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('stock blocks removal and the dialog remains available to retry', (tester) async {
    final repo = _Repository()..failure = 'PRODUCT_HAS_STOCK';
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) => TextButton(
      child: const Text('فتح'), onPressed: () => showDialog<String>(context: context,
        builder: (_) => GroceryRemoveProductDialog(repository: repo, productId: 'bread', productName: 'خبز')),
    )))));
    await tester.tap(find.text('فتح'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف المنتج'));
    await tester.pumpAndSettle();
    expect(find.textContaining('للمنتج كمية موجودة'), findsOneWidget);
    expect(find.byType(GroceryRemoveProductDialog), findsOneWidget);
    repo.failure = null;
    await tester.tap(find.widgetWithText(FilledButton, 'حذف المنتج'));
    await tester.pumpAndSettle();
    expect(find.byType(GroceryRemoveProductDialog), findsNothing);
    expect(repo.requests.last['product_id'], 'bread');
  });
}
