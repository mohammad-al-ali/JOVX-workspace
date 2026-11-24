import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/grocery/domain/grocery_checkout_rules.dart';

void main() {
  group('Dukan catalog price guard', () {
    test('rejects missing, zero and negative prices', () {
      expect(hasPositiveCatalogPrice({}), isFalse);
      expect(hasPositiveCatalogPrice({'list_price_syp': 0}), isFalse);
      expect(hasPositiveCatalogPrice({'list_price_syp': -1}), isFalse);
    });

    test('accepts a positive price', () {
      expect(hasPositiveCatalogPrice({'list_price_syp': '1500'}), isTrue);
    });
  });

  group('Dukan delivery phone validation', () {
    test('rejects empty and too-short phone numbers', () {
      expect(isValidDeliveryPhone(''), isFalse);
      expect(isValidDeliveryPhone('12345'), isFalse);
    });

    test('accepts supported phone punctuation with at least six digits', () {
      expect(isValidDeliveryPhone('+963 999 999 999'), isTrue);
      expect(isValidDeliveryPhone('(0999) 123-456'), isTrue);
    });

    test('rejects letters', () {
      expect(isValidDeliveryPhone('0999ABC123'), isFalse);
    });
  });

  test('delivery options are canonical, unique and city-scoped', () {
    final options = <Map<String, dynamic>>[
      {'city': 'الحسكة', 'area': 'العزيزية'},
      {'city': 'الحسكة', 'area': 'الصالحية'},
      {'city': 'الحسكة', 'area': 'العزيزية'},
      {'city': 'القامشلي', 'area': 'الوسطى'},
    ];
    expect(canonicalDeliveryCities(options), ['الحسكة', 'القامشلي']);
    expect(canonicalDeliveryAreas(options, 'الحسكة'), ['الصالحية', 'العزيزية']);
  });
}
