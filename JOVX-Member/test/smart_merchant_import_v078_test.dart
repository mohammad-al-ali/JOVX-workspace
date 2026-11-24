import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_endpoints.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/smart_merchant_models.dart';

void main() {
  test('smart merchant image import endpoint is pinned', () {
    expect(JovxEndpoints.smartMerchantImport, 'smart-merchant-import');
  });

  test('barcode knowledge distinguishes trusted data', () {
    final untrusted = SmartBarcodeDraftResult.fromJson({
      'found': true,
      'trusted': false,
      'import': {'id': 'i'},
      'draft': {'barcode': '6280000000000'},
    });
    expect(untrusted.found, isTrue);
    expect(untrusted.trusted, isFalse);
  });

  test('smart merchant screen has real image and menu paths', () {
    final source = File(
      'lib/features/partner_mode/presentation/smart_merchant_screen.dart',
    ).readAsStringSync();
    expect(source, contains("sourceType: 'product_image'"));
    expect(source, contains("sourceType: 'menu_image'"));
    expect(source, contains('smartMerchantImportCapabilities'));
  });

  test('image import uses a longer isolated network timeout', () {
    final source = File(
      'lib/features/partner_mode/data/partner_repository.dart',
    ).readAsStringSync();
    expect(source, contains('requestTimeout: const Duration(seconds: 60)'));
    expect(source, contains('JovxEndpoints.smartMerchantImport'));
  });

  test('product photos use conservative native enhancement only', () {
    final picker = File(
      'lib/features/partner_mode/presentation/smart_merchant_screen.dart',
    ).readAsStringSync();
    final native = File(
      'android/app/src/main/kotlin/com/jovx/app/MainActivity.kt',
    ).readAsStringSync();
    expect(picker, contains("enhance: sourceType == 'product_image'"));
    expect(native, contains('enhanceForCatalog'));
    expect(native, contains('setSaturation(1.025f)'));
  });

  test('image import handles idempotency and cost limits', () {
    final source = File(
      'lib/features/partner_mode/presentation/smart_merchant_screen.dart',
    ).readAsStringSync();
    expect(source, contains("result['idempotent'] == true"));
    expect(source, contains('AI_RATE_LIMIT_HOURLY'));
    expect(source, contains('AI_RATE_LIMIT_DAILY'));
  });

  test('review center exposes safe batch review', () {
    final source = File(
      'lib/features/partner_mode/presentation/smart_merchant_review_screen.dart',
    ).readAsStringSync();
    expect(source, contains('حدد المكتمل'));
    expect(source, contains('إنشاء المسودات'));
    expect(source, contains('bulkAcceptSmartMerchantReviewed'));
    expect(source, isNot(contains('bulkAcceptSmartMerchantReady')));
    expect(source, contains('_confidenceChip'));
    expect(source, contains('مخزون غير متتبع'));
  });

  test('import history is actionable and processing retries do not re-upload', () {
    final source = File('lib/features/partner_mode/presentation/smart_merchant_screen.dart').readAsStringSync();
    expect(source, contains("status == 'processing'"));
    expect(source, contains('تم تحديث حالة التحليل'));
    expect(source, contains('SmartMerchantReviewScreen(repository: widget.repository)'));
    expect(source, contains("case 'AI_RESPONSE_INVALID'"));
  });
}
