import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/grocery/grocery_admin_rules.dart';

void main() {
  group('Dukan pricing rules', () {
    test('requires a positive list price', () {
      expect(isValidGroceryPricing(listPriceSyp: null), isFalse);
      expect(isValidGroceryPricing(listPriceSyp: 0), isFalse);
      expect(isValidGroceryPricing(listPriceSyp: -1), isFalse);
    });

    test('member price cannot exceed list price', () {
      expect(isValidGroceryPricing(listPriceSyp: 1000, memberPriceSyp: 1001), isFalse);
      expect(isValidGroceryPricing(listPriceSyp: 1000, memberPriceSyp: 900), isTrue);
    });

    test('cost cannot be negative', () {
      expect(isValidGroceryPricing(listPriceSyp: 1000, costPriceSyp: -1), isFalse);
      expect(isValidGroceryPricing(listPriceSyp: 1000, costPriceSyp: 700), isTrue);
    });
  });

  test('activation requires a positive current price', () {
    expect(productCanBeActivated({}), isFalse);
    expect(productCanBeActivated({'list_price_syp': 0}), isFalse);
    expect(productCanBeActivated({'list_price_syp': 1}), isTrue);
  });
}
