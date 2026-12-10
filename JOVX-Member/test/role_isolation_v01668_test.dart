import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('member login rejects non-member sessions before persistence', () {
    // Behaviour is covered by test/features/auth/api_member_auth_repository_test.dart.
    final source = File('lib/features/auth/data/api_member_auth_repository.dart')
        .readAsStringSync();

    // The card holder's sign-in accepts only MEMBER; the role is checked, and any
    // other session ended, before the session is stored.
    expect(source, contains("accepted: 'MEMBER'"));
    expect(source, contains('LoginFailureReason.notAMember'));

    final guard = source.indexOf('if (role != accepted)');
    final write = source.indexOf('await _sessions.writeMember(');
    expect(guard, greaterThanOrEqualTo(0));
    expect(write, greaterThan(guard));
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
