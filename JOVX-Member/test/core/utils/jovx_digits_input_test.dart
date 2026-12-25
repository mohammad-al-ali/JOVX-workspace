import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_digits_input.dart';

String _typed(TextInputFormatter formatter, String text) => formatter
    .formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length)),
    )
    .text;

void main() {
  test('Arabic and Persian digits become Latin ones, Latin ones stay, the rest is dropped', () {
    const whole = JovxDigitsInputFormatter();
    expect(_typed(whole, '٠١٢٣٤٥٦٧٨٩'), '0123456789');
    expect(_typed(whole, '۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    expect(_typed(whole, '1٢۳'), '123');
    expect(_typed(whole, '١٢٬٠٠٠ ل.س'), '12000');
    expect(_typed(whole, 'abc'), '');
  });

  test('the decimal one keeps a point, written in Arabic, as a comma or as a point', () {
    const decimal = JovxDigitsInputFormatter.decimal();
    expect(_typed(decimal, '٧٫٥'), '7.5');
    expect(_typed(decimal, '7,5'), '7.5');
    expect(_typed(decimal, '7.5%'), '7.5');
  });

  test('the cursor stays where the typing was, also when a character before it is dropped', () {
    const value = TextEditingValue(text: '١x٢٣', selection: TextSelection.collapsed(offset: 3));
    final result = const JovxDigitsInputFormatter().formatEditUpdate(TextEditingValue.empty, value);
    expect(result.text, '123');
    expect(result.selection, const TextSelection.collapsed(offset: 2));
  });

  testWidgets('a six-digit field takes six Arabic digits', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextField(
            controller: controller,
            inputFormatters: [const JovxDigitsInputFormatter(), LengthLimitingTextInputFormatter(6)],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '١٢٣٤٥٦٧');
    expect(controller.text, '123456');
  });
}
