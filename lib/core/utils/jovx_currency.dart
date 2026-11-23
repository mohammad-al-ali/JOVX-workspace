/// JOVX currency contract after the Syrian redenomination.
///
/// Backend/storage values are intentionally NOT rewritten. One stored legacy
/// SYP unit is treated as one qirsh of the new Syrian pound, therefore:
///   100 stored units == 1.00 new SYP.
///
/// Keeping the ledger in integer minor units preserves historical precision,
/// idempotency keys, balances, reports, and all existing financial records.
class JovxCurrency {
  static const int storageUnitsPerSyp = 100;
  static const String symbol = 'SYP';

  const JovxCurrency._();

  /// Formats an internal integer amount as new Syrian pounds, without symbol.
  static String format(int storageValue) {
    final negative = storageValue < 0;
    final absolute = storageValue.abs();
    final whole = absolute ~/ storageUnitsPerSyp;
    final minor = absolute % storageUnitsPerSyp;
    final grouped = _group(whole);
    final decimals = minor == 0 ? '' : '.${minor.toString().padLeft(2, '0')}';
    return '${negative ? '-' : ''}$grouped$decimals';
  }

  static String formatWithUnit(int storageValue) => '${format(storageValue)} $symbol';

  /// Semantic formatter for backend `*_syp` ledger/storage values.
  ///
  /// Despite the field suffix, JOVX's active redenomination contract stores
  /// money in integer minor units: 100 stored units == 1.00 current SYP.
  /// Keep member savings on the same contract as Store/Partner money so every
  /// screen renders an identical amount from the same stored value.
  static String formatSyp(int storageValue) => format(storageValue);

  static String formatSypWithUnit(int storageValue) =>
      '${formatSyp(storageValue)} $symbol';

  /// Groups a plain integer (for points/counts). No currency scaling is applied.
  static String formatNumber(int value) {
    final negative = value < 0;
    return '${negative ? '-' : ''}${_group(value.abs())}';
  }

  /// Text suitable for an editable field (no thousands separators).
  static String inputText(int storageValue) {
    final negative = storageValue < 0;
    final absolute = storageValue.abs();
    final whole = absolute ~/ storageUnitsPerSyp;
    final minor = absolute % storageUnitsPerSyp;
    final decimals = minor == 0 ? '' : '.${minor.toString().padLeft(2, '0')}';
    return '${negative ? '-' : ''}$whole$decimals';
  }

  /// Parses a new-SYP amount entered by a human to the integer storage unit.
  /// Supports Arabic/Persian digits and the Arabic decimal separator.
  static int? parseInput(String raw, {bool allowNegative = false}) {
    var value = _latinDigits(raw.trim())
        .replaceAll('٬', '')
        .replaceAll(' ', '')
        .replaceAll('٫', '.');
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

    if (!RegExp(r'^\d+(?:\.\d{0,2})?$').hasMatch(value)) return null;
    final parts = value.split('.');
    final whole = int.tryParse(parts[0]);
    if (whole == null) return null;
    final fractionRaw = parts.length == 1 ? '' : parts[1];
    final fraction = fractionRaw.isEmpty
        ? 0
        : int.tryParse(fractionRaw.padRight(2, '0'));
    if (fraction == null) return null;

    final result = whole * storageUnitsPerSyp + fraction;
    return negative ? -result : result;
  }

  static double asSyp(num storageValue) => storageValue / storageUnitsPerSyp;

  static String compact(int storageValue, {int decimals = 2}) {
    final amount = asSyp(storageValue);
    final abs = amount.abs();
    if (abs < 1000) return format(storageValue);
    if (abs < 1000000) return '${_trim((amount / 1000).toStringAsFixed(decimals))} ألف';
    return '${_trim((amount / 1000000).toStringAsFixed(decimals))} مليون';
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

  static String _trim(String value) => value.replaceFirst(RegExp(r'\.?0+$'), '');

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
