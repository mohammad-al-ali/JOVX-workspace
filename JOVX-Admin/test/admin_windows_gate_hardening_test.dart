import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('preinstall gate stops on every failed native command', () {
    final gate = File('PREINSTALL_GATE_WINDOWS.ps1').readAsStringSync();

    expect(gate, contains('function Invoke-Checked'));
    expect(gate, contains('Invoke-Checked "flutter clean"'));
    expect(gate, contains('Invoke-Checked "flutter pub get"'));
    expect(gate, contains('Invoke-Checked "flutter analyze"'));
    expect(gate, contains('Invoke-Checked "flutter test"'));
    expect(gate, contains('Invoke-Checked "flutter build apk --profile"'));
    expect(gate, contains(r'if (-not (Test-Path $ProfileApk))'));
  });

  test('Gradle repair is targeted and keeps a recoverable backup', () {
    final repair = File('REPAIR_GRADLE_LOCK_WINDOWS.ps1').readAsStringSync();

    expect(repair, contains(r'caches\$GradleVersion\fileHashes'));
    expect(repair, contains('.gradle-repair-backup'));
    expect(repair, contains('Move-Item -LiteralPath'));
    expect(repair, isNot(contains('Remove-Item')));
    expect(repair, isNot(contains('caches" -Recurse')));
  });
}
