import '../localization/jovx_l10n.dart';

/// JOVX money formatting. Amounts are whole Syrian pounds exactly as the API
/// stores and returns them: no scaling is applied in either direction.
class JovxCurrency {
  static const String symbol = 'SYP';

  const JovxCurrency._();

  /// Formats an amount with thousands separators, without symbol.
  static String format(int amount) =>
      '${amount < 0 ? '-' : ''}${_group(amount.abs())}';

  static String formatWithUnit(int amount) => '${format(amount)} $symbol';

  /// Formatter for backend `*_syp` values.
  static String formatSyp(int amount) => format(amount);

  static String formatSypWithUnit(int amount) => '${formatSyp(amount)} $symbol';

  /// Groups a plain integer (for points/counts).
  static String formatNumber(int value) => format(value);

  /// Text suitable for an editable field (no thousands separators).
  static String inputText(int amount) => amount.toString();

  /// Parses an amount entered by a human. Supports Arabic/Persian digits and
  /// thousands separators. Amounts are whole pounds, so a fractional part is
  /// only accepted when it is zero ("125.00").
  static int? parseInput(String raw, {bool allowNegative = false}) {
    var value = _latinDigits(
      raw.trim(),
    ).replaceAll('٬', '').replaceAll(' ', '').replaceAll('٫', '.');
    // Some device keyboards emit a decimal comma. Treat a single comma with
    // one/two trailing digits as decimal; otherwise treat commas as grouping.
    if (!value.contains('.') && RegExp(r'^[-+]?\d+,\d{1,2}$').hasMatch(value)) {
      value = value.replaceAll(',', '.');
    } else {
      value = value.replaceAll(',', '');
    }
    if (value.isEmpty) return null;

    var negative = false;
    if (value.startsWith('-')) {
      if (!allowNegative) return null;
      negative = true;
      value = value.substring(1);
    } else if (value.startsWith('+')) {
      value = value.substring(1);
    }

    if (!RegExp(r'^\d+(?:\.0{0,2})?$').hasMatch(value)) return null;
    final whole = int.tryParse(value.split('.').first);
    if (whole == null) return null;
    return negative ? -whole : whole;
  }

  static double asSyp(num amount) => amount.toDouble();

  static String compact(int amount, {int decimals = 2}) {
    final abs = amount.abs();
    if (abs < 1000) return format(amount);
    if (abs < 1000000)
      return jovxL10n.currencyCompactThousand(_trim((amount / 1000).toStringAsFixed(decimals)));
    return jovxL10n.currencyCompactMillion(_trim((amount / 1000000).toStringAsFixed(decimals)));
  }

  static String _group(int value) {
    final raw = value.toString();
    final out = StringBuffer();
    for (var index = 0; index < raw.length; index++) {
      if (index > 0 && (raw.length - index) % 3 == 0) out.write(',');
      out.write(raw[index]);
    }
    return out.toString();
  }

  static String _trim(String value) =>
      value.replaceFirst(RegExp(r'\.?0+$'), '');

  static String _latinDigits(String value) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    var out = value;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
    }
    return out;
  }
}
