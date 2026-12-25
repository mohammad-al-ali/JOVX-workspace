import 'package:flutter/services.dart';

String normalizeAdminNumber(String raw) => _latinDigits(raw.trim());

/// Arabic and Persian digits as Latin ones; the length never changes.
String _latinDigits(String raw) {
  return raw.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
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

/// Whole-number and PIN fields: Arabic and Persian digits become Latin ones as they are typed or pasted, and
/// everything else is dropped.
final class AdminDigitsInputFormatter extends TextInputFormatter {
  const AdminDigitsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      FilteringTextInputFormatter.digitsOnly.formatEditUpdate(
        oldValue,
        newValue.copyWith(text: _latinDigits(newValue.text)),
      );
}

/// Decimal fields: the same digits, and `٫` becomes a point. A comma stays in the text, where [parseAdminDecimal]
/// refuses it: it may mean a decimal or thousands, and guessing would save another number. [signed] keeps a minus,
/// for coordinates.
final class AdminDecimalInputFormatter extends TextInputFormatter {
  const AdminDecimalInputFormatter({this.signed = false});

  final bool signed;

  static final _unsignedCharacters = FilteringTextInputFormatter.allow(RegExp('[0-9.,]'));
  static final _signedCharacters = FilteringTextInputFormatter.allow(RegExp('[0-9.,-]'));

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      (signed ? _signedCharacters : _unsignedCharacters).formatEditUpdate(
        oldValue,
        newValue.copyWith(text: _latinDigits(newValue.text).replaceAll('٫', '.')),
      );
}
