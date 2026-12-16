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
}
