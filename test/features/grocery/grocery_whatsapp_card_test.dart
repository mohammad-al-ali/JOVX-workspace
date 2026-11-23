import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_whatsapp_card.dart';

class _Repository implements AdminRepository {
  final calls = <String>[];
  @override
  Future<Map<String, dynamic>> groceryOrderAction(String action, Map<String, dynamic> data) async {
    calls.add(action);
    return {'phone': '963939709662', 'message': 'مطلوب 2 ربطة خبز'};
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('legacy order has no invented deadline', () {
    expect(groceryDeadlineLabel(null), contains('غير محدد'));
    expect(groceryDeadlineLabel('2026-09-24T15:00:00Z'), contains('18:00'));
  });
  testWidgets('save start before opening WhatsApp; retain reopen and completion actions', (tester) async {
    final repo = _Repository();
    var opened = false;
    const channel = MethodChannel('jovx/admin_whatsapp');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      expect(repo.calls, ['whatsapp_draft']);
      expect(call.arguments['phone'], '963939709662');
      opened = true;
      return true;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: GroceryWhatsAppCard(
      repository: repo,
      order: {'id': 'order', 'order_number': 'DHC-test', 'status': 'picking', 'estimated_total_syp': 3700000,
        'address_snapshot': {'delivery_channel': 'whatsapp'},
        'items': [{'requested_quantity': 2, 'product_name_snapshot': 'خبز'}]},
      onRefresh: () async {},
    ))));
    expect(find.text('تم التسليم'), findsNothing);
    expect(find.text('انطلق للتوصيل'), findsOneWidget);
    await tester.tap(find.text('إعادة فتح رسالة الأرشفة'));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(find.text('إعادة فتح رسالة الأرشفة'), findsOneWidget);
    expect(find.textContaining('37,000'), findsOneWidget);
  });
}
