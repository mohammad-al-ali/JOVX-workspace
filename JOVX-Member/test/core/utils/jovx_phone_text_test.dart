import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_member_presentation.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_phone_input.dart';

void main() {
  group('JovxMemberPresentation.phone', () {
    test('a stored Syrian mobile is spaced in the international form', () {
      expect(JovxMemberPresentation.phone('+963987654321'), '+963 987 654 321');
      expect(JovxMemberPresentation.phone(' +963944123456 '), '+963 944 123 456');
    });

    test('anything else is shown as it is stored', () {
      expect(JovxMemberPresentation.phone('+971501234567'), '+971501234567');
      expect(JovxMemberPresentation.phone('+96311234567'), '+96311234567');
      expect(JovxMemberPresentation.phone('0987654321'), '0987654321');
      expect(JovxMemberPresentation.phone(''), '');
    });
  });

  group('jovxPhoneInput', () {
    String typed(String text) => jovxPhoneInput
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;

    test('every spelling of one number passes through unchanged', () {
      for (final spelling in ['+963987654321', '0987654321', '987654321', '00963 987 654 321']) {
        expect(typed(spelling), spelling);
      }
    });

    test('Arabic and Persian digits are kept; letters and dashes are dropped', () {
      expect(typed('٠٩٨٧'), '٠٩٨٧');
      expect(typed('۰۹'), '۰۹');
      expect(typed('0987-654-321 abc'), '0987654321 ');
    });
  });
}
