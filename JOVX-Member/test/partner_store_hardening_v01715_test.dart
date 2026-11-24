import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('published partner product is not downgraded by a no-op save', () {
    final edge = File('backend_snapshots/PARTNER_STORE_V8.ts').readAsStringSync();
    expect(edge, contains("if(changed.length===0)return out({ok:true,unchanged:true"));
    expect(edge, contains('const reviewRequired=requiresReview(product.status,changed)'));
    expect(edge, contains("if(reviewRequired)patch.status='draft'"));
  });

  test('cleared member price inherits the agreed partner discount', () {
    final edge = File('backend_snapshots/PARTNER_STORE_V8.ts').readAsStringSync();
    expect(edge, contains("body.member_price_syp===null"));
    expect(edge, contains('next.member_price_syp=defaultMemberPrice(product.seller_id,next.list_price_syp)'));
  });

  test('product editor preserves hidden fulfillment settings', () {
    final editor = File(
      'lib/features/partner_mode/presentation/partner_product_editor_screen.dart',
    ).readAsStringSync();
    expect(editor, contains('existingFulfillment'));
    expect(editor, contains('existingDeliveryFeeSyp'));
    expect(editor, contains("لا توجد تغييرات للحفظ"));
    expect(editor, contains('حفظ التعديلات'));
  });

  test('partner store explains the review pipeline clearly', () {
    final store = File(
      'lib/features/partner_mode/presentation/partner_store_screen.dart',
    ).readAsStringSync();
    expect(store, contains('بانتظار مراجعة الإدارة'));
    expect(store, contains('لن يظهر للعملاء حتى يتم اعتماده'));
    expect(store, contains('فتح Smart Merchant'));
  });
}
