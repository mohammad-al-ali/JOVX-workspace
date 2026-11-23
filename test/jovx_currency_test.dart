import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';

void main() {
  group('JovxCurrency redenomination contract', () {
    test('formats storage units as current Syrian pounds', () {
      expect(JovxCurrency.format(100000), '1,000');
      expect(JovxCurrency.format(37500), '375');
      expect(JovxCurrency.format(12550), '125.50');
      expect(JovxCurrency.format(12505), '125.05');
      expect(JovxCurrency.format(10), '0.10');
    });

    test('parses current Syrian pound inputs to integer storage units', () {
      expect(JovxCurrency.parseInput('1000'), 100000);
      expect(JovxCurrency.parseInput('125.50'), 12550);
      expect(JovxCurrency.parseInput('125٫50'), 12550);
      expect(JovxCurrency.parseInput('125,50'), 12550);
      expect(JovxCurrency.parseInput('1,000'), 100000);
      expect(JovxCurrency.parseInput('١٢٥٫٥٠'), 12550);
    });

    test('does not scale non-currency numbers', () {
      expect(JovxCurrency.formatNumber(8408), '8,408');
    });
  });
}
