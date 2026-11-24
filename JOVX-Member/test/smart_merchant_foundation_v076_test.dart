import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_endpoints.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/smart_merchant_models.dart';

void main() {
  test('smart merchant endpoint is stable', () {
    expect(JovxEndpoints.smartMerchant, 'smart-merchant');
  });

  test('store health parses score and tasks', () {
    final health = SmartMerchantHealth.fromJson({
      'score': 78,
      'item_count': 20,
      'factors': {
        'catalog': 25,
        'pricing': 20,
        'images': 10,
        'organization': 13,
        'profile': 10,
      },
      'tasks': [
        {'key': 'missing_images', 'title': 'أضف الصور', 'points': 5},
      ],
    });

    expect(health.score, 78);
    expect(health.itemCount, 20);
    expect(health.factors['pricing'], 20);
    expect(health.tasks.single.points, 5);
  });

  test('barcode result never assumes a known product', () {
    final result = SmartBarcodeDraftResult.fromJson({
      'found': false,
      'import': {'id': 'import-1'},
      'draft': {'barcode': '6281234567890'},
    });

    expect(result.found, isFalse);
    expect(result.draft['suggested_name'], isNull);
  });
}
