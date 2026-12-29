import 'admin_week.dart';

Map<String, dynamic> mapOf(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}

List<Map<String, dynamic>> mapList(dynamic value) {
  if (value is! List) return const <Map<String, dynamic>>[];
  return value
      .whereType<Map>()
      .map((row) => Map<String, dynamic>.from(row))
      .toList();
}

String s(dynamic value, [String fallback = '']) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

int i(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double d(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

bool b(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value == 1 || value == '1' || value == 'true') return true;
  if (value == 0 || value == '0' || value == 'false') return false;
  return fallback;
}

const int jovxCurrencyStorageScale = 100;

String money(dynamic value) => '${moneyNumber(value)} ل.س';

String moneyNumber(dynamic value) {
  final storage = i(value);
  final negative = storage < 0;
  final absolute = storage.abs();
  final whole = absolute ~/ jovxCurrencyStorageScale;
  final minor = absolute % jovxCurrencyStorageScale;
  final decimals = minor == 0 ? '' : '.${minor.toString().padLeft(2, '0')}';
  return '${negative ? '-' : ''}${_group(whole)}$decimals';
}

String moneyInput(dynamic value) {
  final storage = i(value);
  final negative = storage < 0;
  final absolute = storage.abs();
  final whole = absolute ~/ jovxCurrencyStorageScale;
  final minor = absolute % jovxCurrencyStorageScale;
  final decimals = minor == 0 ? '' : '.${minor.toString().padLeft(2, '0')}';
  return '${negative ? '-' : ''}$whole$decimals';
}

int? parseMoney(String raw, {bool allowNegative = false}) {
  var value = _latinDigits(raw.trim())
      .replaceAll('٬', '')
      .replaceAll(' ', '')
      .replaceAll('٫', '.');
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
  final fraction = fractionRaw.isEmpty ? 0 : int.tryParse(fractionRaw.padRight(2, '0'));
  if (fraction == null) return null;
  final result = whole * jovxCurrencyStorageScale + fraction;
  return negative ? -result : result;
}

String number(dynamic value) => _group(i(value));

String _group(int value) {
  final negative = value < 0;
  final raw = value.abs().toString();
  final out = StringBuffer();
  for (var index = 0; index < raw.length; index++) {
    if (index > 0 && (raw.length - index) % 3 == 0) out.write(',');
    out.write(raw[index]);
  }
  return negative ? '-$out' : '$out';
}

String _latinDigits(String value) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  var out = value;
  for (var index = 0; index < 10; index++) {
    out = out.replaceAll(arabic[index], '$index').replaceAll(persian[index], '$index');
  }
  return out;
}

String dateTimeText(dynamic raw) {
  final local = AdminWeek.localDateTime(raw);
  if (local == null) return '—';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
}

String dateText(dynamic raw) {
  final value = DateTime.tryParse(raw?.toString() ?? '');
  if (value == null) return '—';
  final local = value.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year}';
}

String roleArabic(String role) {
  return switch (role) {
    'super_admin' => 'مدير عام',
    'admin' => 'إدارة',
    'membership_ops' => 'إدارة العضويات',
    'partner_ops' => 'إدارة الشركاء',
    'finance' => 'المالية',
    'support' => 'الدعم',
    _ => role,
  };
}

String statusArabic(String status) {
  return switch (status) {
    'active' => 'فعال',
    'suspended' => 'معلق',
    'paused' => 'متوقف مؤقتًا',
    'inactive' => 'غير فعال',
    'attention' => 'بحاجة انتباه',
    'cancelled' => 'ملغي',
    'ready' => 'جاهز',
    'claimed' => 'مفعّل',
    'blocked' => 'محظور',
    'published' => 'منشور',
    'draft' => 'مسودة',
    'pending_approval' => 'بانتظار الموافقة',
    'terminated' => 'منتهي',
    'archived' => 'مؤرشف',
    'pending' => 'بانتظار الشريك',
    'accepted' => 'تم التأكيد',
    'preparing' => 'قيد التجهيز',
    'out_for_delivery' => 'خرج للتوصيل',
    'completed' => 'مكتمل',
    'confirmed' => 'مؤكدة',
    'reversed' => 'معكوسة',
    'waiting_support' => 'بانتظار الدعم',
    'waiting_member' => 'بانتظار رد العميل',
    'closed' => 'مغلق',
    'approved' => 'مقبول',
    'rejected' => 'مرفوض',
    'revoked' => 'ملغاة',
    'processing' => 'قيد المعالجة',
    'used' => 'مستخدمة',
    'expired' => 'منتهية',
    'locked' => 'مقفل',
    'not_required' => 'لا يحتاج مراجعة',
    _ => status.isEmpty ? '—' : status,
  };
}
