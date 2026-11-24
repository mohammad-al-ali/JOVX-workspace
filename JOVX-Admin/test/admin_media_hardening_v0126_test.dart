import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('native admin image import bounds source size and decoded pixels', () {
    final source = File('android/app/src/main/kotlin/com/jovx/admin/MainActivity.kt').readAsStringSync();
    expect(source, contains('25L * 1024L * 1024L'));
    expect(source, contains('40_000_000L'));
    expect(source, contains('validateDimensions'));
    expect(source, contains('decoder.setTargetSize'));
    expect(source, contains('inJustDecodeBounds = true'));
  });
}
