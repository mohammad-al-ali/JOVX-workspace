import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_whatsapp.dart';

DirectoryStore _store(String id, {String phone = '', int? distance}) =>
    DirectoryStore(
      id: id,
      name: 'متجر $id',
      whatsappPhone: phone,
      distanceMeters: distance,
    );

void main() {
  group('whatsappUri', () {
    test('is wa.me with the digits of the E.164 phone and the message', () {
      final uri = whatsappUri('+963944123456', 'مرحباً، أنا عضو في JOVX')!;
      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/963944123456');
      expect(uri.queryParameters, {'text': 'مرحباً، أنا عضو في JOVX'});
      expect(uri.hasFragment, isFalse);
      expect(uri.toString(), startsWith('https://wa.me/963944123456?text='));
      expect(uri.toString(), isNot(contains('+')), reason: 'no plus anywhere');
    });

    test('keeps & # ? % and spaces of a product name inside the message', () {
      const name = 'قميص & بنطال #1 100% (للسؤال؟ نعم)';
      final message = productWhatsappMessage(name);
      final uri = whatsappUri('+963944123456', message)!;
      expect(uri.queryParametersAll.keys, ['text']);
      expect(uri.queryParameters['text'], message);
      expect(uri.hasFragment, isFalse);
      // The raw link has none of the characters that would end the message.
      final raw = uri.toString().split('?text=').last;
      for (final bad in ['&', '#', '?', ' ', '+']) {
        expect(raw, isNot(contains(bad)), reason: bad);
      }
    });

    test('is null when the phone has no digit', () {
      expect(whatsappUri('', 'hi'), isNull);
      expect(whatsappUri('+', 'hi'), isNull);
      expect(whatsappUri('  ', 'hi'), isNull);
      expect(whatsappUri('abc', 'hi'), isNull);
    });

    test('carries nothing but the number and the message', () {
      final uri = whatsappUri('+963944123456', 'hello')!;
      expect(uri.userInfo, isEmpty);
      expect(uri.port, 443);
      expect(uri.pathSegments, ['963944123456']);
      expect(uri.queryParameters.keys, ['text']);
    });
  });

  group('the messages', () {
    test('the product message names the product', () {
      expect(
        productWhatsappMessage('قميص قطني'),
        'مرحباً، أستفسر عن المنتج: قميص قطني — من تطبيق JOVX',
      );
      expect(
        productWhatsappMessage('  قميص  '),
        'مرحباً، أستفسر عن المنتج: قميص — من تطبيق JOVX',
      );
    });

    test('the partner greeting follows the sign-in', () {
      expect(partnerWhatsappMessage(signedIn: true), 'مرحباً، أنا عضو في JOVX');
      expect(
        partnerWhatsappMessage(signedIn: false),
        'مرحباً، أتواصل معكم عبر تطبيق JOVX',
      );
    });
  });

  group('partnerWhatsappPhone', () {
    test('every store of the partner carries the number: that number', () {
      final phone = partnerWhatsappPhone([
        _store('a', phone: '+963944123456', distance: 5000),
        _store('b', phone: '+963944123456', distance: 100),
        _store('c', phone: '+963944123456'),
      ]);
      expect(phone, '+963944123456');
    });

    test('the first store that has one, whatever the distances', () {
      final phone = partnerWhatsappPhone([
        _store('none', distance: 100),
        _store('first', phone: '+963944000001', distance: 9000),
        _store('second', phone: '+963944000002', distance: 10),
      ]);
      expect(phone, '+963944000001');
    });

    test('null when no store has a usable phone', () {
      expect(partnerWhatsappPhone(const []), isNull);
      expect(partnerWhatsappPhone([_store('a'), _store('b', phone: '+')]), isNull);
    });
  });
}
