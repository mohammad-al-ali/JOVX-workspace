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
    // The visitor's page words live in the localization layer.
    expect(
      File('lib/core/localization/jovx_guest_gate_strings.dart').readAsStringSync(),
      contains("'الخصوصية والشروط'"),
    );
    expect(source, contains("'الدعم وخيارات المساعدة'"));
  });

  test('the diagnostics screen is gone from the account screen', () {
    final source = File(
      'lib/features/profile/presentation/profile_screen.dart',
    ).readAsStringSync();

    expect(source, isNot(contains('AppDiagnosticsScreen')));
    expect(source, isNot(contains('JOVX_DIAGNOSTICS')));
  });
}
