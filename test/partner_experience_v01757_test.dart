import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_product_pricing.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_store_order_models.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_product_editor_screen.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_store_orders_screen.dart';

class _Sessions extends SessionStore {
  @override
  Future<StoredSession?> readPartner() async => null;
}

class _Repository extends PartnerRepository {
  _Repository() : super(sessions: _Sessions());
  int creates = 0;
  int loads = 0;
  bool failOrders = false;
  Completer<List<PartnerStoreOrder>>? response;
  @override
  Future<List<PartnerStoreOrder>> storeOrders() async {
    loads++;
    if (failOrders) throw Exception('offline');
    return response == null ? [] : response!.future;
  }
  @override
  Future<Map<String, dynamic>> createStoreProduct({
    required String sellerId, required String name, required String category,
    required String description, required int listPriceSyp, required int? memberPriceSyp,
    required int stockQty,
    int rewardPoints = 0, required String fulfillment, required int deliveryFeeSyp,
    required int? etaMinutes, String? pricingMode, String? inventoryMode, String? requestId,
  }) async {
    creates++;
    return {'id':'new-product', 'name':name, 'category':category, 'description':description,
      'list_price_syp':listPriceSyp, 'member_price_syp':204000, 'stock_qty':stockQty,
      'fulfillment':fulfillment, 'delivery_fee_syp':deliveryFeeSyp, 'eta_minutes':etaMinutes,
      'specs':{'jovx_pricing_mode':pricingMode}, 'status':'draft', 'review_state':'pending', 'images':[]};
  }
}

void main() {
  test('full store amounts and Arabic quantities preserve their units', () {
    expect(PartnerProductPricing.integer('٤٥'),45);
    expect(PartnerProductPricing.integer('۱۰۰۰'),1000);
    expect(PartnerProductPricing.inherited(240000,1500),204000);
    expect(PartnerProductPricing.preview('٣٦٠٠٠٠','',true,1500),contains('306,000'));
    expect(PartnerProductPricing.preview('360000','300000',false,1500),contains('60,000'));
  });

  testWidgets('new product has photos and saving stays in the editor without duplicate create', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(MaterialApp(home: PartnerProductEditorScreen(repository: repository,
      sellerId:'seller', sellerSettings:const {'default_discount_bps':1500})));
    await tester.pumpAndSettle();
    expect(find.text('صور المنتج'),findsOneWidget);
    final name = find.widgetWithText(TextField,'اسم المنتج');
    await tester.ensureVisible(name);
    await tester.enterText(name,'منتج تجريبي');
    final category = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(category);
    await tester.tap(category);await tester.pumpAndSettle();
    await tester.tap(find.text('مكسرات').last);await tester.pumpAndSettle();
    final price = find.byKey(const Key('partner-product-list-price'));
    await tester.scrollUntilVisible(price,250,scrollable:find.byType(Scrollable).first);
    await tester.enterText(price,'240000');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('partner-product-save'));
    await tester.scrollUntilVisible(save,250,scrollable:find.byType(Scrollable).first);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.creates,1);
    expect(find.byType(PartnerProductEditorScreen),findsOneWidget);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.creates,1);
    expect(find.text('لا توجد تغييرات للحفظ.'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('back preserves the editing route until the draft choice is confirmed', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(body:
      TextButton(onPressed: () => Navigator.push<void>(context, MaterialPageRoute(builder: (_) =>
        PartnerProductEditorScreen(repository: repository, sellerId: 'seller'))), child: const Text('فتح'))))));
    await tester.tap(find.text('فتح'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'اسم المنتج'), 'مسودة');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('رجوع'));
    await tester.pumpAndSettle();
    expect(find.text('لديك تعديلات غير محفوظة'), findsOneWidget);
    await tester.tap(find.text('احتفظ بالمسودة وغادر'));
    await tester.pumpAndSettle();
    expect(find.byType(PartnerProductEditorScreen), findsNothing);
    expect(find.text('فتح'), findsOneWidget);
    expect(repository.creates, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('order refreshes share one request and a failed refresh is visible', (tester) async {
    final repository = _Repository()..response = Completer<List<PartnerStoreOrder>>();
    await tester.pumpWidget(MaterialApp(home: PartnerStoreOrdersScreen(repository:repository)));
    await tester.pump();
    expect(repository.loads,1);
    await tester.pump(const Duration(seconds:30));
    expect(repository.loads,1);
    repository.response!.complete([]);
    await tester.pumpAndSettle();
    expect(find.textContaining('آخر تحديث'),findsOneWidget);
    repository.failOrders = true;
    await tester.pump(const Duration(seconds:30));
    await tester.pumpAndSettle();
    expect(find.textContaining('تعذر تحديث الطلبات'),findsOneWidget);
    expect(find.text('يحتاج تحديثًا'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
