import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/utils/admin_utils.dart';

void main() {
  group('Admin SYP redenomination contract', () {
    test('formats storage units as current Syrian pounds', () {
      expect(moneyNumber(100000), '1,000');
      expect(moneyNumber(37500), '375');
      expect(moneyNumber(12550), '125.50');
      expect(moneyNumber(10), '0.10');
    });

    test('parses human current-SYP input to storage units', () {
      expect(parseMoney('1000'), 100000);
      expect(parseMoney('125.50'), 12550);
      expect(parseMoney('125٫50'), 12550);
      expect(parseMoney('125,50'), 12550);
      expect(parseMoney('1,000'), 100000);
      expect(parseMoney('-12.50', allowNegative: true), -1250);
    });

    test('plain counters are not redenominated', () {
      expect(number(8408), '8,408');
    });
  });
}
