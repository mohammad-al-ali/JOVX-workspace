import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/cards/cards_screen.dart';

class CardsRepository implements AdminRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  final registered = <String>[];
  @override
  Future<Map<String, dynamic>> cards({
    String status = '',
    String query = '',
  }) async => {'rows': []};
  @override
  Future<Map<String, dynamic>> registerCard(String barcode) async {
    registered.add(barcode);
    return {'ok': true, 'result': 'registered_new'};
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  testWidgets('admin can manually register an EAN-13 card from cards screen', (
    tester,
  ) async {
    final repo = CardsRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CardsScreen(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('إضافة بطاقة زبون بالمسح'), findsOneWidget);
    expect(find.text('مراجعة طلبات دخول الزبائن'), findsNothing);
    await tester.tap(find.text('إدخال الباركود يدويًا'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '1234567890123');
    await tester.pump();
    await tester.tap(find.text('تسجيل البطاقة'));
    await tester.pumpAndSettle();
    expect(repo.registered, ['1234567890123']);
    expect(find.textContaining('تم تسجيل البطاقة.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('read-only admin has no card registration controls', (
    tester,
  ) async {
    final repo = CardsRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CardsScreen(repository: repo, canWrite: false)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('إضافة بطاقة زبون بالمسح'), findsNothing);
    expect(find.text('إدخال الباركود يدويًا'), findsNothing);
    expect(repo.registered, isEmpty);
  });
}
