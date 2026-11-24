import '../lib/features/grocery/grocery_receipt_input.dart';
void main() {
  var checks = 0;
  void check(bool value) { if (!value) throw StateError('check ${checks+1} failed'); checks++; }
  check(parseReceiptQuantity('٢٠') == 20);
  check(parseReceiptQuantity('۲٫۵') == 2.5);
  check(parseReceiptQuantity('2,5') == 2.5);
  check(parseReceiptQuantity('0.125') == .125);
  for (final value in ['0','-1','NaN','Infinity','1.2345','1,2,3','1e2','']) { check(parseReceiptQuantity(value) == null); }
  final now = DateTime.utc(2026,10,20,10);
  check(validReceiptExpiry('', requiredDate: true, now: now) != null);
  check(validReceiptExpiry('', requiredDate: false, now: now) == null);
  check(validReceiptExpiry('٢٠٢٦-١٠-٢٠', requiredDate: true, now: now) == null);
  check(validReceiptExpiry('2026-02-31', requiredDate: false, now: now) != null);
  check(validReceiptExpiry('2026-10-19', requiredDate: false, now: now) != null);
  check(validReceiptExpiry('2026-10-20', requiredDate: true, now: DateTime.utc(2026,10,20,22)) != null);
  print('$checks receipt input checks passed');
}
