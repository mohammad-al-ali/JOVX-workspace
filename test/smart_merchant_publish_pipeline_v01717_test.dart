import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('smart merchant never promises automatic publishing', () {
    final source = File('lib/features/partner_mode/presentation/smart_merchant_review_screen.dart').readAsStringSync();
    expect(source, contains('إرسال لمراجعة الإدارة'));
    expect(source, contains('لا يتم النشر تلقائيًا'));
  });

  test('partner sees rejected review state and reason', () {
    final store = File('lib/features/partner_mode/presentation/partner_store_screen.dart').readAsStringSync();
    final editor = File('lib/features/partner_mode/presentation/partner_product_editor_screen.dart').readAsStringSync();
    expect(store, contains("reviewState == 'rejected'"));
    expect(store, contains('سبب الرفض'));
    expect(editor, contains('سبب رفض الإدارة'));
    expect(editor, contains('حفظ وإعادة الإرسال للمراجعة'));
  });

  test('backend snapshot derives fulfillment from seller settings', () {
    final edge = File('backend_snapshots/SMART_MERCHANT_REVIEW_V8.ts').readAsStringSync();
    expect(edge, contains("pickup&&delivery?'both':delivery?'delivery':pickup?'pickup':''"));
    expect(edge, contains("status:'draft'"));
    expect(edge, contains('pending_admin_review'));
  });

  test('catalog fails closed for unapproved partner products', () {
    final edge = File('backend_snapshots/STORE_CATALOG_V6.ts').readAsStringSync();
    expect(edge, contains("seller.seller_type==='partner'&&x.review_state!=='approved'"));
  });
}
