import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_setup_dialog.dart';

Future<void> openForm(WidgetTester tester, {
  bool pickup = false,
  Map<String, dynamic> initial = const {},
  required Future<void> Function(Map<String, dynamic>) onSave,
}) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
    builder: (context) => TextButton(
      onPressed: () => showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => GrocerySetupDialog(pickup: pickup, initial: initial, onSave: onSave),
      ),
      child: const Text('open'),
    ),
  ))));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('failed save retains input and retry key, then closes on success', (tester) async {
    final attempts = <Map<String, dynamic>>[];
    await openForm(tester, onSave: (values) async {
      attempts.add(values);
      if (attempts.length == 1) throw StateError('offline');
    });
    await tester.enterText(find.byKey(const ValueKey('name_ar')), 'مشروبات');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.byType(GrocerySetupDialog), findsOneWidget);
    expect(find.text('مشروبات'), findsOneWidget);
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(attempts.length, 2);
    expect(attempts[0]['code'], attempts[1]['code']);
    expect(find.byType(GrocerySetupDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending save blocks repeated submit and cancel', (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await openForm(tester, onSave: (_) { calls++; return pending.future; });
    await tester.enterText(find.byKey(const ValueKey('name_ar')), 'مشروبات');
    await tester.tap(find.text('حفظ'));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'إلغاء')).onPressed, isNull);
    expect(calls, 1);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.byType(GrocerySetupDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancel while input focused unmounts cleanly without saving', (tester) async {
    var calls = 0;
    await openForm(tester, onSave: (_) async { calls++; });
    await tester.enterText(find.byKey(const ValueKey('name_ar')), 'منظفات');
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(tester.takeException(), isNull);
    expect(find.byType(GrocerySetupDialog), findsNothing);
  });

  testWidgets('pickup rejects invalid coordinates and saves numeric coordinates', (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic>? saved;
    await openForm(tester, pickup: true, initial: {
      'name': 'دكان الحارة', 'phone': '0998888888', 'city': 'الحسكة',
      'area': 'مرشو', 'street': 'عنوان الاختبار', 'latitude': '91', 'longitude': '40.745669887506565',
    }, onSave: (values) async { saved = values; });
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    await tester.enterText(find.byKey(const ValueKey('latitude')), '36.509278329477716');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(saved?['latitude'], 36.509278329477716);
    expect(saved?['longitude'], 40.745669887506565);
    expect(find.byType(GrocerySetupDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
