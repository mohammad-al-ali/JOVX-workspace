import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/partners/partner_store_admin_screen.dart';
import 'package:jovx_admin_flutter/features/store/store_catalog_management.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_admin_rules.dart';

class FailingStore implements AdminRepository {
  bool fail = true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<Map<String, dynamic>> store({String section = 'all'}) async {
    if (fail) throw StateError('offline');
    return {'sellers': [], 'products': []};
  }
  @override
  Future<Map<String, dynamic>> productReview() async => {};
}
void main() {
  test('picked quantities accept Arabic weights and reject invalid values', () {
    expect(parseGroceryPickedQuantity('١٫٢٥', weighted: true), 1.25);
    expect(parseGroceryPickedQuantity('۲', weighted: false), 2);
    for (final bad in ['NaN', 'Infinity', '-1', '0', '1,5', 'abc']) {
      expect(parseGroceryPickedQuantity(bad, weighted: true), isNull);
    }
    expect(parseGroceryPickedQuantity('1.5', weighted: false), isNull);
  });
  testWidgets('failed partner load cannot masquerade as a missing store', (t) async {
    final repo = FailingStore();
    await t.pumpWidget(MaterialApp(home: PartnerStoreAdminScreen(
      repository: repo, partner: const {'id': 'p', 'name': 'الشريك'})));
    await t.pumpAndSettle();
    expect(find.text('تفعيل متجر الشريك'), findsNothing);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    repo.fail = false;
    await t.tap(find.text('إعادة المحاولة'));
    await t.pumpAndSettle();
    expect(find.text('تفعيل متجر الشريك'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('catalog failure displays retry instead of an empty catalog', (t) async {
    final repo = FailingStore();
    await t.pumpWidget(MaterialApp(home: StoreCatalogManagementScreen(repository: repo)));
    await t.pumpAndSettle();
    expect(find.text('لا توجد منتجات.'), findsNothing);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    repo.fail = false;
    await t.tap(find.text('إعادة المحاولة'));
    await t.pumpAndSettle();
    expect(find.text('لا توجد منتجات.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
