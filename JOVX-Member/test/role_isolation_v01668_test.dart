import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('member login rejects non-member sessions before persistence', () {
    final source = File('lib/features/auth/data/auth_repository.dart')
        .readAsStringSync();

    expect(source, contains("MEMBER_ACCESS_NOT_ASSIGNED"));
    expect(source, contains("memberData['member_number']"));

    final guard = source.indexOf("MEMBER_ACCESS_NOT_ASSIGNED");
    final write = source.indexOf('await sessions.writeMember(');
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
