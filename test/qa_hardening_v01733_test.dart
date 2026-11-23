import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/config/jovx_config.dart';
import 'package:jovx_flutter_clean/core/diagnostics/jovx_build_info.dart';

void main() {
  test('0.17.67 version metadata and Windows gates are synchronized', () {
    const expected = '0.17.67+1767';
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final preinstall = File('PREINSTALL_GATE_WINDOWS.ps1').readAsStringSync();
    final release = File('RELEASE_GATE_WINDOWS.ps1').readAsStringSync();

    expect(pubspec, contains('version: $expected'));
    expect(JovxConfig.appVersion, '0.17.67');
    expect(JovxConfig.buildNumber, 1767);
    expect(JovxBuildInfo.label, expected);
    expect(preinstall, contains(r'$ExpectedVersion = "0.17.67+1767"'));
    expect(release, contains(r'$ExpectedVersion = "0.17.67+1767"'));
  });

  test('Home V3 has no retired market/mission private helpers', () {
    final home = File('lib/features/home/presentation/home_screen.dart').readAsStringSync();
    for (final retired in <String>[
      '_initializePoints',
      '_hydrateCachedHome',
      '_loadMarketPulse',
      '_formatMarketNumber',
      '_formatChange',
      '_missionPreview',
    ]) {
      expect(home, isNot(contains(retired)));
    }
  });

  test('image proxy helper contains no authorization header', () {
    final headers = File('lib/core/network/jovx_image_headers.dart').readAsStringSync();
    expect(headers, isNot(contains('Authorization')));
    expect(headers, contains('=> null'));
  });
}
