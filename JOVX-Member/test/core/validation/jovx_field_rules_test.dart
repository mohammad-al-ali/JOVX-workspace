import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_digits_input.dart';
import 'package:jovx_flutter_clean/core/validation/jovx_field_rules.dart';

void main() {
  test('takes every way the server takes a phone', () {
    for (final phone in [
      '0944123456', '944123456', '963944123456', '+963944123456', '00963944123456', '+9630944123456', //
      '٠٩٤٤١٢٣٤٥٦', ' 0944 123-456 ', '0112345678', '+905321234567', '+4915112345678',
    ]) {
      expect(JovxFieldRules.isPhone(phone), isTrue, reason: phone);
    }
  });

  test('refuses what cannot be a phone', () {
    for (final phone in ['', '123', '09441234', '09441234567', '+', '+96394412', 'abc', '0944123456x', '9' * 65]) {
      expect(JovxFieldRules.isPhone(phone), isFalse, reason: phone);
    }
  });

  test('a new PIN is six digits and not one of the easy ones', () {
    expect(JovxFieldRules.isPin('048291'), isTrue);
    expect(JovxFieldRules.isPin('04829'), isFalse);
    expect(JovxFieldRules.isWeakPin('345678'), isTrue);
    expect(JovxFieldRules.isWeakPin('048291'), isFalse);
  });

  test('a recovery code is taken in any case, with or without dashes and prefix', () {
    expect(JovxFieldRules.isRecoveryCode('rc-abcd-efgh-jkmn'), isTrue);
    expect(JovxFieldRules.isRecoveryCode('ABCD EFGH JKMN'), isTrue);
    expect(JovxFieldRules.isRecoveryCode('RC-ABCD-EFGH'), isFalse);
  });

  test('links are full ones, of their own site', () {
    expect(JovxFieldRules.isInstagramLink('https://www.instagram.com/jovx'), isTrue);
    expect(JovxFieldRules.isInstagramLink('https://notinstagram.com/jovx'), isFalse);
    expect(JovxFieldRules.isFacebookLink('https://fb.me/jovx'), isTrue);
    expect(JovxFieldRules.isWebsiteLink('https://jovx.sy'), isTrue);
    expect(JovxFieldRules.isWebsiteLink('jovx.sy'), isFalse);
    expect(JovxFieldRules.isWebsiteLink('https://localhost'), isFalse);
  });

  test('a number past its length is not taken, and never cut into another one', () {
    const before = TextEditingValue(text: '1234567');
    TextEditingValue type(String text) =>
        const JovxDigitsInputFormatter(maxDigits: 7).formatEditUpdate(before, TextEditingValue(text: text));
    expect(type('12345678').text, '1234567');
    expect(type('98').text, '98');
  });
}
