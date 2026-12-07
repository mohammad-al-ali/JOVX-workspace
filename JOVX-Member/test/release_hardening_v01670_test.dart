import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android production envelope is hardened', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(gradle, contains('compileSdk = 36'));
    expect(gradle, contains('targetSdk = 36'));
    final releaseBlock = RegExp(
      r'getByName\("release"\)\s*\{([^}]+)\}',
      dotAll: true,
    ).firstMatch(gradle)?.group(1);
    expect(releaseBlock, isNotNull);
    expect(releaseBlock, contains('isDebuggable = false'));
    expect(releaseBlock, contains('signingConfigs.getByName("release")'));
    expect(releaseBlock, isNot(contains('signingConfigs.getByName("debug")')));
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
  });

  test('member PII uses secure storage; the retired Store address is removed', () {
    final cache = File('lib/core/storage/app_cache.dart').readAsStringSync();
    expect(cache, contains('FlutterSecureStorage'));
    expect(cache, contains('_secure.write'));
    // The Store that kept a delivery address is retired: nothing writes one,
    // and what it left on the device is removed at the next start.
    expect(
      File('lib/features/store/data/store_local_storage.dart').existsSync(),
      isFalse,
    );
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('clearRetiredStoreData()'),
    );
  });

  test('notification content is private on lock screen', () {
    final source = File('lib/features/notifications/services/notification_push_service.dart').readAsStringSync();
    expect(source, contains('NotificationVisibility.private'));
    expect(source, isNot(contains('NotificationVisibility.public')));
  });

  test('member shell does not expose retired courier routes', () {
    final source = File('lib/core/router/app_shell.dart').readAsStringSync();
    expect(source, isNot(contains('CourierDashboardScreen')));
    expect(Directory('lib/features/courier_mode').existsSync(), isFalse);
  });

  test('legacy Supabase anon JWT is absent', () {
    final config = File('lib/core/config/jovx_config.dart').readAsStringSync();
    final headers = File('lib/core/network/jovx_image_headers.dart').readAsStringSync();
    expect(config, isNot(contains('supabaseLegacyAnonJwt')));
    expect(headers, isNot(contains('Authorization')));
  });
}

