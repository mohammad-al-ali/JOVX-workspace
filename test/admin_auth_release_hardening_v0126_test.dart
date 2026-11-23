import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('admin uses dedicated auth and clears partial sessions', () {
    final source = File('lib/data/admin_repository.dart').readAsStringSync();
    expect(source, contains("'internal-admin-login'"));
    expect(source, isNot(contains("'internal-member-login'")));
    expect(source, contains('ADMIN_IDENTITY_MISMATCH'));
    expect(source, contains('await sessions.clearIfCurrent(session);'));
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
