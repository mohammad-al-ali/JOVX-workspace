import '../lib/features/store/store_syp.dart';

void main() {
  final cases = <String, int?>{
    '٢٠٠٠': 2000,
    '۲٬۵۰۰': 2500,
    '2,000': 2000,
    '0': 0,
    '': null,
    'abc': null,
    '-1': null,
    '1.5': null,
  };
  for (final entry in cases.entries) {
    if (parseStoreMoney(entry.key) != entry.value)
      throw StateError('Failed ${entry.key}');
  }
  print(
    'PASS: Arabic/Persian digits, separators, zero, invalid/negative/fractional numbers',
  );
}
