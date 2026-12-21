import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catalog fails closed for unapproved partner products', () {
    final edge = File('backend_snapshots/STORE_CATALOG_V6.ts').readAsStringSync();
    expect(edge, contains("seller.seller_type==='partner'&&x.review_state!=='approved'"));
  });
}
