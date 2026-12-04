import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('admin signs in on the Spring server only', () {
    // Behaviour is covered by test/features/auth/admin_auth_repository_test.dart.
    final legacy = File('lib/data/admin_repository.dart').readAsStringSync();
    expect(legacy, isNot(contains("'internal-admin-login'")));
    expect(legacy, isNot(contains("'internal-member-login'")));
    final auth = File(
      'lib/features/auth/data/admin_auth_repository.dart',
    ).readAsStringSync();
    expect(auth, contains("const _staffRoles = {'SUPER_ADMIN', 'ADMIN'};"));
  });

  test('admin Android release envelope is hardened', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(gradle, contains('compileSdk = 36'));
    expect(gradle, contains('targetSdk = 36'));
    expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(manifest, isNot(contains('ACCESS_FINE_LOCATION')));
  });
}
