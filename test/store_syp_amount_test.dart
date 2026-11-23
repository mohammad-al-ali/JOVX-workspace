import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_syp_amount.dart';

void main() {
  group('whole-SYP Store input contract', () {
    test('240000 round-trips without scaling', () {
      final text = StoreSypAmount.inputText(240000);
      expect(text, '240000');
      expect(StoreSypAmount.parseInput(text), 240000);
    });

    test('204000 round-trips without scaling', () {
      final text = StoreSypAmount.inputText(204000);
      expect(text, '204000');
      expect(StoreSypAmount.parseInput(text), 204000);
    });

    test('accepts localized digits and grouping but rejects fractions', () {
      expect(StoreSypAmount.parseInput('٢٤٠٬٠٠٠'), 240000);
      expect(StoreSypAmount.parseInput('240,000'), 240000);
      expect(StoreSypAmount.parseInput('240000.00'), isNull);
      expect(StoreSypAmount.formatWithUnit(36000), '36,000 ل.س');
    });
  });
}
