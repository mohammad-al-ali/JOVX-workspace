import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/diagnostics/jovx_build_info.dart';

void main() {
  test('quality round build identity is current', () {
    expect(JovxBuildInfo.version, '0.17.67');
    expect(JovxBuildInfo.buildNumber, 1767);
    expect(JovxBuildInfo.label, '0.17.67+1767');
  });

  test('member boot staggers refresh when cache exists', () {
    final source = File('lib/core/app/jovx_controller.dart').readAsStringSync();
    expect(source, contains('catalogRefreshDelay'));
    expect(source, contains('Duration(milliseconds: 1200)'));
    expect(source, contains('refreshDelay'));
    expect(source, contains('Duration(milliseconds: 800)'));
  });

  test('partner manual upload keeps session on transient network failure', () {
    final source = File('lib/features/partner_mode/data/partner_repository.dart').readAsStringSync();
    expect(source, contains("error.code == 'SESSION_REFRESH_FAILED'"));
    expect(source, isNot(contains("error.code == 'NETWORK_TIMEOUT'")));
  });
}


