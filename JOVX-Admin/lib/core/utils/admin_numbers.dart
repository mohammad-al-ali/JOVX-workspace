String normalizeAdminNumber(String raw) {
  return raw.trim().replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
    const arabic = '٠١٢٣٤٥٦٧٨٩', persian = '۰۱۲۳۴۵۶۷۸۹';
    final digit = match[0]!;
    return (arabic.contains(digit)
            ? arabic.indexOf(digit)
            : persian.indexOf(digit))
        .toString();
  });
}

int? parseAdminWholeNumber(String raw) {
  final value = normalizeAdminNumber(raw);
  return RegExp(r'^\d+$').hasMatch(value) ? int.tryParse(value) : null;
}

/// Decimal input without grouping separators; accepts Arabic decimal separator.
double? parseAdminDecimal(String raw) {
  final value = normalizeAdminNumber(raw).replaceAll('٫', '.');
  if (!RegExp(r'^\d+(?:\.\d+)?$').hasMatch(value)) return null;
  final number = double.tryParse(value);
  return number != null && number.isFinite ? number : null;
}
