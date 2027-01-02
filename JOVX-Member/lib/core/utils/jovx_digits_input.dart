import 'package:flutter/services.dart';

/// Number fields: Arabic (٠-٩) and Persian (۰-۹) digits are accepted and turned into Latin ones as they are
/// typed or pasted, and everything else is dropped. The field therefore always holds, shows and sends Latin digits.
final class JovxDigitsInputFormatter extends TextInputFormatter {
  /// Whole numbers and PINs. A number longer than [maxDigits] is not taken at all: cutting
  /// a pasted one short would make another number of it.
  const JovxDigitsInputFormatter({this.maxDigits}) : _decimal = false;

  /// Also keeps a decimal point; the Arabic separator (٫) and a comma become one.
  const JovxDigitsInputFormatter.decimal({this.maxDigits}) : _decimal = true;

  final bool _decimal;
  final int? maxDigits;

  static final _notDigit = RegExp('[^0-9]');
  static final _notDecimal = RegExp('[^0-9.]');

  /// [text] with its Arabic and Persian digits as Latin ones; the length never changes.
  static String latin(String text) => String.fromCharCodes([
    for (final unit in text.codeUnits)
      if (unit >= 0x0660 && unit <= 0x0669)
        unit - 0x0660 + 0x30
      else if (unit >= 0x06F0 && unit <= 0x06F9)
        unit - 0x06F0 + 0x30
      else
        unit,
  ]);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = latin(newValue.text);
    if (_decimal) text = text.replaceAll(RegExp('[٫,]'), '.');
    // Same length as what was typed, so the cursor stays valid; the filter then moves it with the text it drops.
    final value = FilteringTextInputFormatter.deny(
      _decimal ? _notDecimal : _notDigit,
    ).formatEditUpdate(oldValue, newValue.copyWith(text: text));
    final most = maxDigits;
    return most != null && value.text.length > most && value.text.length > oldValue.text.length ? oldValue : value;
  }
}
