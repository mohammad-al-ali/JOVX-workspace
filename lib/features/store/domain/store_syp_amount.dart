/// Text conversion for Store prices, which are whole Syrian pounds.
///
/// This contract is intentionally separate from `JovxCurrency`, whose legacy
/// inputs are scaled by 100 for older membership and transaction flows.
abstract final class StoreSypAmount {
  static const _arabicDigits = <String, String>{
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
  };

  static String inputText(int amountSyp) => amountSyp.toString();

  static String format(int amountSyp) {
    final negative = amountSyp < 0;
    final raw = amountSyp.abs().toString();
    final grouped = StringBuffer();
    for (var index = 0; index < raw.length; index++) {
      if (index > 0 && (raw.length - index) % 3 == 0) {
        grouped.write(',');
      }
      grouped.write(raw[index]);
    }
    return '${negative ? '-' : ''}$grouped';
  }

  static String formatWithUnit(int amountSyp) => '${format(amountSyp)} ل.س';

  static int? parseInput(String raw) {
    var normalized = raw.trim();
    for (final entry in _arabicDigits.entries) {
      normalized = normalized.replaceAll(entry.key, entry.value);
    }
    normalized = normalized.replaceAll(RegExp(r'[\s,_٬،]'), '');
    if (!RegExp(r'^\d+$').hasMatch(normalized)) return null;
    return int.tryParse(normalized);
  }
}
