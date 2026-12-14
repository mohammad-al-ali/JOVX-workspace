import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/store/jovx_product_editor_screen.dart';
import 'package:jovx_admin_flutter/features/store/store_admin_screen.dart';

void main() {
  test('retired trip links fall back safely for every legacy wire format', () {
    for (final token in [
      'delivery', 'delivery_ops', 'delivery_trips', 'delivery_attention',
      'delivery_settings', 'courier_assignment',
    ]) {
      for (final field in ['action', 'action_type', 'destination', 'destination_id']) {
        final payload = {field: token, 'job_id': 'old-trip', 'section': 'settings'};
        expect(AdminRouteIntent.isRetiredDeliveryPayload(payload), isTrue);
        expect(AdminRouteIntent.fromPayload(payload).destination,
            AdminDestinationId.dashboard);
      }
    }
  });

  test('grocery notifications land on the dashboard; support keeps its destination', () {
    // Grocery is hidden (owner decision 2026-12-14); a link must not fail.
    for (final token in ['grocery_orders', 'grocery_today', 'grocery_management']) {
      final payload = {'action_type': token, 'order_id': 'order-1'};
      expect(AdminRouteIntent.isRetiredDeliveryPayload(payload), isFalse);
      expect(AdminRouteIntent.fromPayload(payload).destination,
          AdminDestinationId.dashboard);
    }
    final support = {'action_type': 'support_waiting', 'order_id': 'order-1'};
    expect(AdminRouteIntent.isRetiredDeliveryPayload(support), isFalse);
    expect(AdminRouteIntent.fromPayload(support).destination,
        AdminDestinationId.supportWaiting);
    expect(AdminRouteIntent.fromPayload(support).entityId, 'order-1');
    expect(AdminRouteIntent.isRetiredDeliveryPayload({
      'kind': 'admin_delivery_attention',
    }), isTrue);
    expect(AdminRouteIntent.isRetiredDeliveryPayload({
      'destination_id': 'grocery_today',
      'kind': 'admin_delivery_attention',
    }), isFalse);
  });

  testWidgets('legacy product requires an explicit supported fulfillment choice',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _Repository();
    await tester.pumpWidget(MaterialApp(home: JovxProductEditorScreen(
      repository: repo,
      sellerId: 'seller',
      initialProduct: const {
        'id': 'product', 'name': 'منتج قديم', 'public_code': 'old-product',
        'list_price_syp': 1000, 'stock_qty': 1, 'status': 'draft',
        'fulfillment': 'delivery', 'delivery_fee_syp': 500,
      },
    )));
    await tester.scrollUntilVisible(find.text('اختر طريقة الاستلام'), 300,
        scrollable: find.byType(Scrollable).first);
    final field = tester.widget<DropdownButtonFormField<String>>(
      find.byWidgetPredicate((widget) => widget is DropdownButtonFormField<String>
          && widget.decoration.labelText == 'طريقة التسليم'),
    );
    expect(field.initialValue, isNull);
    expect(find.text('رسوم التوصيل (ل.س الجديدة)'), findsNothing);
    await tester.scrollUntilVisible(find.text('حفظ المنتج'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('حفظ المنتج'));
    await tester.pumpAndSettle();
    expect(find.text('اختر الاستلام أو التسليم الرقمي قبل الحفظ.'), findsOneWidget);
    expect(repo.mutations, isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final method in ['delivery', 'pickup']) {
    testWidgets('$method order offers the next action for its delivery method',
        (tester) async {
      final repo = _Repository(method: method);
      await tester.pumpWidget(MaterialApp(home: Scaffold(
        body: StoreOrdersScreen(repository: repo),
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ORDER-1'));
      await tester.pumpAndSettle();
      expect(find.text('إرساله للتوصيل'), findsNothing);
      expect(find.text('تم التسليم'),
          method == 'pickup' ? findsOneWidget : findsNothing);
      if (method == 'delivery') {
        expect(find.text('انطلق للتوصيل'), findsOneWidget);
      }
      expect(repo.mutations, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Repository extends Fake implements AdminRepository {
  final String method;
  final mutations = <Invocation>[];
  _Repository({this.method = 'pickup'});

  @override
  dynamic noSuchMethod(Invocation invocation) {
    mutations.add(invocation);
    return super.noSuchMethod(invocation);
  }

  @override
  Future<Map<String, dynamic>> orders({String section = 'all'}) async => {
    'orders': [{
      'id': 'order', 'order_number': 'ORDER-1', 'status': 'ready',
      'total_syp': 1000, 'money_scale': 1,
      'suborders': [{
        'id': 'suborder', 'seller_name': 'المتجر', 'status': 'ready',
        'fulfillment_method': method, 'total_syp': 1000,
      }],
    }],
  };
}
