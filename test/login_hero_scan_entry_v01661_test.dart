import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('hero login keeps scan primary and moves alternate methods off first screen', () {
    final source = File(
      'lib/features/auth/presentation/login_screen.dart',
    ).readAsStringSync();

    expect(source, contains("assets/auth/login_hero_family_card.jpg"));
    expect(source, contains('JovxWordmark('));
    expect(source, isNot(contains("assets/auth/jovx_logo_gold.png")));
    expect(source, contains('CardActivationScreen(controller: controller)'));
    expect(source, contains('_OtherLoginMethodsScreen'));
    expect(source, contains('_MemberPhoneLoginScreen'));
    expect(source, contains('FamilyAccessScreen(controller: controller)'));
    expect(source, contains('controller.continueAsGuest()'));
    expect(source, isNot(contains('const CourierLoginScreen()')));
  });
}
