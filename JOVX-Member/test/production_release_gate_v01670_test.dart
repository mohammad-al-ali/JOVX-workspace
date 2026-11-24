import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('final Windows release gate blocks legacy Firebase and missing signing', () {
    final gate = File('RELEASE_GATE_WINDOWS.ps1').readAsStringSync();
    expect(gate, contains('LegacyFirebaseAppId'));
    expect(gate, contains('JOVX_KEYSTORE_PATH'));
    expect(gate, contains('flutter analyze --fatal-infos --fatal-warnings'));
    expect(gate, contains('flutter build appbundle --release'));
    expect(gate, contains('jarsigner -verify'));
  });
}
