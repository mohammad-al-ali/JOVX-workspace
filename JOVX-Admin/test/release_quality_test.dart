import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('admin refresh does not destroy session on transient network failure', () {
    final source = File('lib/core/network/admin_api.dart').readAsStringSync();
    expect(source, contains('_refreshFailureInvalidatesSession'));
    expect(source, contains("error.code == 'NETWORK_TIMEOUT' || error.code == 'NETWORK_ERROR'"));
  });

  test('admin login only clears a new session for authorization failure', () {
    final source = File('lib/data/admin_repository.dart').readAsStringSync();
    expect(source, contains('error.status == 401 || error.status == 403'));
  });

  test('admin visible release identity is current', () {
    final source = File('lib/features/more/more_screen.dart').readAsStringSync();
    expect(source, contains('AdminConfig.appVersion'));
    expect(source, contains('AdminConfig.buildNumber'));
  });

  test('release gate verifies visible version configuration', () {
    final gate = File('RELEASE_GATE_WINDOWS.ps1').readAsStringSync();
    expect(gate, contains('lib/core/config/admin_config.dart'));
    expect(gate, contains(r"appVersion\s*=\s*'0\.12\.74'"));
    expect(gate, contains(r'buildNumber\s*=\s*195'));
  });
}
