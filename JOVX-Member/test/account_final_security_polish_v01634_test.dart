import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('account security recovery screen uses Arabic recovery-code labels', () {
    final source = File('lib/features/auth/presentation/pin_recovery_screen.dart').readAsStringSync();
    expect(source, contains('رمز الاسترداد'));
    expect(source, contains('استرجاع رمز PIN'));
    expect(source, isNot(contains("labelText: 'Recovery Code'")));
  });

  test('family removal keeps an explicit destructive confirmation', () {
    final source = File('lib/features/family/presentation/family_screen.dart').readAsStringSync();
    expect(source, contains('إزالة الفرد'));
    expect(source, contains('إلغاء'));
    expect(source, contains('colorScheme.error'));
  });

  test('android image pipeline applies EXIF orientation before square crop', () {
    final source = File('android/app/src/main/kotlin/com/jovx/app/MainActivity.kt').readAsStringSync();
    expect(source, contains('ExifInterface'));
    expect(source, contains('applyExifOrientation(bitmap, readExifOrientation(uri))'));
  });
}
