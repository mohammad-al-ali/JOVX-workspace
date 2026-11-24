import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/store/store_admin_screen.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_whatsapp_card.dart';

class FlowRepository extends Fake implements AdminRepository {
  final steps = <String>[];
  final Completer<Map<String, dynamic>>? pending;
  FlowRepository({this.pending});
  @override
  Future<Map<String, dynamic>> orderStep(
    String id,
    String status, {
    String reason = '',
  }) async {
    steps.add(status);
    return pending?.future ??
        Future.value({'phone': '963939709662', 'message': 'رسالة اختبار'});
  }

  @override
  Future<Map<String, dynamic>> groceryOrderAction(
    String action,
    Map<String, dynamic> data,
  ) async {
    steps.add(action);
    return {'phone': '963939709662', 'message': 'رسالة اختبار'};
  }
}

Future<void> store(
  WidgetTester tester,
  FlowRepository repo,
  String status,
  String method,
) async {
  await tester.binding.setSurfaceSize(const Size(390, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StoreOrderQueue(
          repository: repo,
          onRefresh: () async {},
          data: {
            'orders': [
              {
                'id': 'order',
                'order_number': 'ORD-TEST',
                'status': 'processing',
                'payment_method': 'points',
                'suborders': [
                  {
                    'id': 'sub',
                    'status': status,
                    'fulfillment_method': method,
                    'seller_name': 'متجر النقاط',
                    'items': [],
                  },
                ],
              },
            ],
          },
        ),
      ),
    ),
  );
  await tester.tap(find.text('ORD-TEST'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'confirm once, archive after persistence, repeated taps disabled',
    (tester) async {
      final pending = Completer<Map<String, dynamic>>();
      final repo = FlowRepository(pending: pending);
      var opened = 0;
      const channel = MethodChannel('jovx/admin_whatsapp');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            expect(repo.steps, ['accepted']);
            opened++;
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      await store(tester, repo, 'pending', 'pickup');
      expect(find.text('بدء التجهيز'), findsNothing);
      await tester.tap(find.text('تأكيد الطلب وإرسال للأرشفة'));
      await tester.pump();
      expect(opened, 0);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'تأكيد الطلب وإرسال للأرشفة'),
      );
      expect(button.onPressed, isNull);
      pending.complete({'phone': '963939709662', 'message': 'test'});
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(repo.steps, ['accepted']);
      expect(tester.takeException(), isNull);
    },
  );
  for (final method in ['pickup', 'delivery']) {
    testWidgets('$method confirmed order has exactly its next action', (
      tester,
    ) async {
      final repo = FlowRepository();
      await store(tester, repo, 'accepted', method);
      final label = method == 'pickup' ? 'جاهز للاستلام' : 'انطلق للتوصيل';
      expect(find.text('تم التسليم'), findsNothing);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(repo.steps, [method == 'pickup' ? 'ready' : 'out_for_delivery']);
    });
  }
  testWidgets('ready store handoff is one action with no member OTP dialog', (
    tester,
  ) async {
    final repo = FlowRepository();
    await store(tester, repo, 'ready', 'pickup');
    await tester.tap(find.text('تم التسليم'));
    await tester.pumpAndSettle();
    expect(repo.steps, ['completed']);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('رمز التسليم'), findsNothing);
  });
  testWidgets('grocery in transit completes directly for fixed quantities', (
    tester,
  ) async {
    final repo = FlowRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GroceryWhatsAppCard(
            repository: repo,
            onRefresh: () async {},
            order: {
              'id': 'grocery',
              'status': 'out_for_delivery',
              'payment_method': 'cash_on_delivery',
              'address_snapshot': {'delivery_channel': 'whatsapp'},
              'items': [
                {
                  'id': 'item',
                  'sale_type': 'piece',
                  'requested_quantity': 1,
                  'product_name_snapshot': 'منتج',
                },
              ],
            },
          ),
        ),
      ),
    );
    expect(find.text('انطلق للتوصيل'), findsNothing);
    await tester.tap(find.text('تم التسليم'));
    await tester.pumpAndSettle();
    expect(repo.steps, ['complete_whatsapp']);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
