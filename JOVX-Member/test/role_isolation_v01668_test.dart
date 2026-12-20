import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('phone login accepts only a card holder or a partner, and checks the role before persistence', () {
    // Behaviour is covered by test/features/auth/api_member_auth_repository_test.dart.
    final source = File('lib/features/auth/data/api_member_auth_repository.dart')
        .readAsStringSync();

    // The phone sign-in accepts a card holder and a partner (or its employee); the role
    // is checked, and any other session ended, before a session is stored.
    expect(source, contains("accepted: const {'MEMBER', 'PARTNER', 'PARTNER_EMPLOYEE'}"));
    expect(source, contains('LoginFailureReason.notAMember'));

    final guard = source.indexOf('!accepted.contains(role)');
    expect(guard, greaterThanOrEqualTo(0));
    expect(source.indexOf('await _sessions.writePartner('), greaterThan(guard));
    expect(source.indexOf('await _sessions.writeMember('), greaterThan(guard));
  });

  test('member app keeps partner route but excludes courier route', () {
    final source = File('lib/features/auth/presentation/login_screen.dart')
        .readAsStringSync();

    expect(source, contains('const PartnerLoginScreen()'));
    expect(source, isNot(contains('const CourierLoginScreen()')));
    expect(source, contains('text.partner'));
    expect(source, isNot(contains('text.courier')));
  });
}
