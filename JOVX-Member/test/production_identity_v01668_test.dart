import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/diagnostics/jovx_build_info.dart';

void main() {
  test('JOVX production identity is consistent', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final activity = File('android/app/src/main/kotlin/com/jovx/app/MainActivity.kt').readAsStringSync();
    final partners = File('lib/features/partners/presentation/widgets/partners_map_sheet.dart').readAsStringSync();

    expect(gradle, contains('namespace = "com.jovx.app"'));
    expect(gradle, contains('applicationId = "com.jovx.app"'));
    expect(manifest, contains('android:label="JOVX"'));
    expect(manifest, contains('@mipmap/ic_launcher_round'));
    expect(activity, contains('package com.jovx.app'));
    expect(partners, contains("userAgentPackageName: 'com.jovx.app'"));
    expect(JovxBuildInfo.version, '0.17.67');
    expect(JovxBuildInfo.buildNumber, 1767);
  });
}

