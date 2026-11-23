import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_endpoints.dart';

void main() {
  test('Smart Merchant review endpoint is pinned', () {
    expect(JovxEndpoints.smartMerchantReview, 'smart-merchant-review');
  });

  test('review center keeps sensitive approval explicit', () {
    final source = File(
      'lib/features/partner_mode/presentation/smart_merchant_review_screen.dart',
    ).readAsStringSync();
    expect(source, contains('الاعتماد هنا ينشئ مسودة منتج'));
    expect(source, contains('لا يتم النشر تلقائيًا'));
    expect(source, contains('checkSmartMerchantDuplicate'));
    expect(source, contains('suggested_list_price_syp'));
  });

  test('repository exposes review lifecycle', () {
    final source = File(
      'lib/features/partner_mode/data/partner_repository.dart',
    ).readAsStringSync();
    expect(source, contains('smartMerchantDrafts'));
    expect(source, contains('updateSmartMerchantDraft'));
    expect(source, contains('acceptSmartMerchantDraft'));
    expect(source, contains('rejectSmartMerchantDraft'));
  });
}
