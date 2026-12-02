import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';

void main() {
  group('JovxCurrency shows amounts as stored', () {
    test('formats whole pounds with grouping and no scaling', () {
      expect(JovxCurrency.format(100000), '100,000');
      expect(JovxCurrency.format(4000), '4,000');
      expect(JovxCurrency.format(375), '375');
      expect(JovxCurrency.format(-12550), '-12,550');
      expect(JovxCurrency.formatSypWithUnit(1950), '1,950 SYP');
    });

    test('parses typed amounts to the same whole number', () {
      expect(JovxCurrency.parseInput('1000'), 1000);
      expect(JovxCurrency.parseInput('1,000'), 1000);
      expect(JovxCurrency.parseInput('١٬٠٠٠'), 1000);
      expect(JovxCurrency.parseInput('125.00'), 125);
      expect(JovxCurrency.inputText(1000), '1000');
    });

    test('rejects fractions instead of guessing', () {
      expect(JovxCurrency.parseInput('125.50'), isNull);
      expect(JovxCurrency.parseInput('125٫50'), isNull);
      expect(JovxCurrency.parseInput('125,50'), isNull);
      expect(JovxCurrency.parseInput('-5'), isNull);
      expect(JovxCurrency.parseInput('-5', allowNegative: true), -5);
    });

    test('compacts large amounts', () {
      expect(JovxCurrency.compact(950), '950');
      expect(JovxCurrency.compact(125000), '125 ألف');
      expect(JovxCurrency.compact(2500000), '2.5 مليون');
    });

    test('plain numbers use the same grouping', () {
      expect(JovxCurrency.formatNumber(8408), '8,408');
    });
  });
}
