import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_product_editor_screen.dart';

void main() {
  testWidgets('unchanged partner product keeps whole-SYP values',
      (tester) async {
    final repository = _RecordingPartnerRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: PartnerProductEditorScreen(
          repository: repository,
          sellerId: 'cc2cb1a0-b4b3-4f40-a57f-1bd6bf2ee4a9',
          product: const {
            'id': 'bd77fbcd-807e-4453-a106-a21a2df06a94',
            'public_code': 'farhan-mixed-nuts-1kg',
            'name': 'مكسرات مشكلة – 1 كغ',
            'category': 'مكسرات',
            'description': '',
            'list_price_syp': 240000,
            'member_price_syp': 204000,
            'stock_qty': 9999,
            'fulfillment': 'both',
            'delivery_fee_syp': 0,
            'eta_minutes': 15,
            'status': 'published',
            'review_state': 'approved',
            'images': [],
          },
        ),
      ),
    );

    final listPriceFinder =
        find.byKey(const Key('partner-product-list-price'));
    await tester.scrollUntilVisible(
      listPriceFinder,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final listField = tester.widget<TextField>(listPriceFinder);
    final memberPriceFinder =
        find.byKey(const Key('partner-product-member-price'));
    await tester.scrollUntilVisible(
      memberPriceFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final memberField = tester.widget<TextField>(memberPriceFinder);
    expect(listField.controller?.text, '240000');
    expect(memberField.controller?.text, '204000');

    final save = find.byKey(const Key('partner-product-save'));
    await tester.scrollUntilVisible(
      save,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(save);
    await tester.pump();
    expect(find.text('لا توجد تغييرات للحفظ.'), findsOneWidget);
    expect(repository.updateCalls, 0);
  });
}

class _RecordingPartnerRepository extends PartnerRepository {
  _RecordingPartnerRepository() : super(sessions: _EmptySessionStore());
  int updateCalls = 0;

  @override
  Future<Map<String, dynamic>> updateStoreProduct({
    required String productId,
    required String name,
    required String category,
    required String description,
    required int listPriceSyp,
    required int? memberPriceSyp,
    required int stockQty,
    int rewardPoints = 0,
    required String fulfillment,
    required int deliveryFeeSyp,
    required int? etaMinutes,
    String? pricingMode,
    String? inventoryMode,
    String? expectedUpdatedAt,
  }) async {
    updateCalls += 1;
    return <String, dynamic>{};
  }
}

class _EmptySessionStore extends SessionStore {
  @override
  Future<StoredSession?> readPartner() async => null;
}
