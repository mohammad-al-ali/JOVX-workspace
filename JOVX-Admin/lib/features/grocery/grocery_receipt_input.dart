String receiptLatinDigits(String raw) {
  var value = raw.trim();
  for (var n = 0; n < 10; n++) {
    value = value
        .replaceAll('٠١٢٣٤٥٦٧٨٩'[n], '$n')
        .replaceAll('۰۱۲۳۴۵۶۷۸۹'[n], '$n');
  }
  return value;
}

double? parseReceiptQuantity(String raw) {
  final text = receiptLatinDigits(
    raw,
  ).replaceAll('٫', '.').replaceAll(',', '.');
  if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(text)) return null;
  final value = double.tryParse(text);
  return value != null && value.isFinite && value > 0 && value <= 999999999
      ? value
      : null;
}

String? validReceiptExpiry(
  String raw, {
  required bool requiredDate,
  DateTime? now,
}) {
  final text = receiptLatinDigits(raw);
  if (text.isEmpty)
    return requiredDate ? 'تاريخ الصلاحية مطلوب لهذا المنتج.' : null;
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text))
    return 'أدخل التاريخ بصيغة YYYY-MM-DD.';
  final parsed = DateTime.tryParse('${text}T00:00:00Z');
  if (parsed == null || parsed.toIso8601String().substring(0, 10) != text)
    return 'تاريخ الصلاحية غير صحيح.';
  final local = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 3));
  if (parsed.isBefore(DateTime.utc(local.year, local.month, local.day)))
    return 'لا يمكن استلام بضاعة منتهية الصلاحية.';
  return null;
}
