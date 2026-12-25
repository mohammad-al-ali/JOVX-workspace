import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/utils/admin_numbers.dart';

void main() {
  const formatter = AdminDigitsInputFormatter();

  TextEditingValue typed(String text, {int? cursor}) => formatter.formatEditUpdate(
    TextEditingValue.empty,
    TextEditingValue(text: text, selection: TextSelection.collapsed(offset: cursor ?? text.length)),
  );

  test('Arabic and Persian digits become Latin ones, the rest is dropped', () {
    expect(typed('٠١٢٣٤٥٦٧٨٩').text, '0123456789');
    expect(typed('۰۱۲۳۴۵۶۷۸۹').text, '0123456789');
    expect(typed(' 1٢۳ abc').text, '123');
  });

  test('decimals: the Arabic separator becomes a point, a comma stays to be refused, a minus only when signed', () {
    String decimal(String text, {bool signed = false}) => AdminDecimalInputFormatter(signed: signed)
        .formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length)),
        )
        .text;
    expect(decimal('٧٫٥'), '7.5');
    expect(decimal('-٧ كغ'), '7');
    expect(decimal('-٣٦٫٥', signed: true), '-36.5');
    expect(decimal('1,000'), '1,000');
    expect(parseAdminDecimal('1,000'), isNull);
  });

  test('the cursor stays where the typing was', () {
    final value = typed('١x٢٣', cursor: 3);
    expect(value.text, '123');
    expect(value.selection, const TextSelection.collapsed(offset: 2));
  });
}
