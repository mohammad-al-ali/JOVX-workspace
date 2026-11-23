import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('member login CTA is pinned above the keyboard', () {
    final source = File(
      'lib/features/auth/presentation/login_screen.dart',
    ).readAsStringSync();

    expect(source, contains('bottomNavigationBar: keyboardVisible'));
    expect(source, contains('_loginActionButton(c)'));
    expect(source, contains('if (!keyboardVisible)'));
    expect(source, contains("const Text('دخول العضو')"));
  });

  test('existing scanned card switches from activation to login context', () {
    final source = File(
      'lib/features/card/presentation/card_activation_screen.dart',
    ).readAsStringSync();

    expect(source, contains('step == _CardStep.pin'));
    expect(source, contains("'تسجيل الدخول ببطاقة JOVX'"));
    expect(
      source,
      contains("'البطاقة معروفة. أدخل PIN الخاص بعضويتك لإكمال تسجيل الدخول.'"),
    );
    expect(source, contains("child: Text(busy ? 'جاري الدخول...' : 'دخول')"));
  });

  test('card flow exposes network timeout feedback without backend changes', () {
    final source = File(
      'lib/features/card/presentation/card_activation_screen.dart',
    ).readAsStringSync();

    expect(source, contains("'NETWORK_TIMEOUT'"));
    expect(source, contains("'NETWORK_ERROR'"));
    expect(source, contains('repo.loginExisting('));
  });
}
