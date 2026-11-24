import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('profile final polish keeps member-facing copy concise', () {
    final source = File(
      'lib/features/profile/presentation/profile_screen.dart',
    ).readAsStringSync();

    expect(source, contains("label: 'يوم متبقٍ'"));
    expect(source, contains("title: const Text('حذف الصورة')"));
    expect(source, contains("'شاهد سجل التوفير والعمليات'"));
    expect(source, contains("'رصيدك وسجل النقاط والمكافآت'"));
    expect(source, contains("'بياناتي الشخصية'"));
    expect(source, contains("'رمز PIN، الاسترداد، الخصوصية وحذف الحساب'"));
    expect(source, contains("'الخصوصية والشروط'"));
    expect(source, contains("'الدعم وخيارات المساعدة'"));
  });

  test('diagnostics entry is production-hidden by default', () {
    final source = File(
      'lib/features/profile/presentation/profile_screen.dart',
    ).readAsStringSync();

    expect(source, contains("bool.fromEnvironment("));
    expect(source, contains("'JOVX_DIAGNOSTICS'"));
    expect(source, contains('defaultValue: false'));
    expect(source, contains('if (_profileDiagnosticsEnabled)'));
  });
}
