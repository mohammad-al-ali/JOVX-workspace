import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:jovx_flutter_clean/features/card/data/card_repository.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_screen.dart';

void main() {
  test('scan token keeps expiry metadata', () {
    final value = MemberScanToken.fromJson({
      'scan_token': 'JX1.test.secure-token',
      'expires_at': DateTime.now()
          .add(const Duration(seconds: 55))
          .toUtc()
          .toIso8601String(),
      'expires_in': 60,
    });

    expect(value.token, 'JX1.test.secure-token');
    expect(value.remainingSeconds(), greaterThan(0));
  });

  test('relative token lifetime is anchored and eventually expires', () {
    final token = MemberScanToken.fromJson({'scan_token': 'test', 'expires_in': 20});
    expect(token.expiresAt, isNotNull);
    expect(token.remainingSeconds(), inInclusiveRange(1, 21));
    expect(token.remainingSeconds(token.expiresAt!.add(const Duration(seconds: 1))), 0);
  });

  test('malformed expiry falls back to bounded relative lifetime', () {
    final token = MemberScanToken.fromJson({
      'scan_token': 'test', 'expires_at': 'invalid', 'expires_in': 10,
    });
    expect(token.expiresAt, isNotNull);
    expect(token.remainingSeconds(token.expiresAt!.add(const Duration(seconds: 1))), 0);
  });

  test('an explicit expired server deadline is never extended', () {
    final token = MemberScanToken.fromJson({
      'scan_token': 'test', 'expires_at': '2000-01-01T00:00:00Z', 'expires_in': 60,
    });
    expect(token.expired, isTrue);
  });

  testWidgets('digital card renders a real QR widget', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MemberQrCode(
            data: 'JX1.test.secure-token',
          ),
        ),
      ),
    );

    expect(find.byType(QrImageView), findsOneWidget);
    final semanticsFinder = find.byWidgetPredicate(
      (widget) => widget is Semantics &&
          widget.properties.label == 'رمز QR لبطاقة JOVX',
    );
    expect(semanticsFinder, findsOneWidget);
    final semantics = tester.widget<Semantics>(semanticsFinder);
    expect(semantics.properties.image, isTrue);
  });
}

