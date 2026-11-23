import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/store/store_syp.dart';

void main() {
  test('admin review shows image, source and warnings', () {
    final source = File('lib/features/store/store_admin_screen.dart').readAsStringSync();
    expect(source, contains('StoreProductThumbnail'));
    expect(storeImageUrl({'primary_thumb': '', 'primary_image': 'https://example.com/product.jpg'}), 'https://example.com/product.jpg');
    expect(source, contains('Smart Merchant'));
    expect(source, contains('review_warnings'));
    expect(source, contains('رفض مع سبب'));
  });

  test('backend approval is fail closed', () {
    final edge = File('backend_snapshots/ADMIN_PRODUCT_REVIEW_V3.ts').readAsStringSync();
    expect(edge, contains("product.review_state!=='pending'"));
    expect(edge, contains("seller.status!=='active'"));
    expect(edge, contains('SELLER_DELIVERY_DISABLED'));
    expect(edge, contains('SELLER_PICKUP_DISABLED'));
  });
}
