import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final source = File(
    'lib/features/auth/presentation/pin_recovery_screen.dart',
  ).readAsStringSync();

  test('PIN recovery is split into recovery data and new PIN steps', () {
    expect(source, contains("'بيانات الاسترداد'"));
    expect(source, contains("'تعيين PIN جديد'"));
    expect(source, contains("'1 من 2'"));
    expect(source, contains("'2 من 2'"));
    expect(source, contains("'لن يتم تغيير رمز PIN في هذه الخطوة.'"));
  });

  test('PIN recovery keeps reset atomic and server-backed', () {
    expect(source, contains('repository.resetPin('));
    expect(source, contains('identifier: id'));
    expect(source, contains('recoveryCode: recovery'));
    expect(source, contains('newPin: pin'));
    expect(
      source,
      contains('سيتم التحقق من بيانات الاسترداد عند تأكيد التغيير.'),
    );
  });

  test('PIN recovery protects keyboard flow and secret entry', () {
    expect(source, contains('resizeToAvoidBottomInset: true'));
    expect(source, contains('MediaQuery.viewInsetsOf(context).bottom'));
    expect(source, contains('Scrollable.ensureVisible('));
    expect(source, contains('FilteringTextInputFormatter.digitsOnly'));
    expect(source, contains("tooltip: obscureNewPin ? 'إظهار PIN' : 'إخفاء PIN'"));
    expect(source, contains("tooltip: obscureConfirmPin ? 'إظهار PIN' : 'إخفاء PIN'"));
  });

  test('success view rotates and requires saving the recovery code', () {
    expect(source, contains("'رمز الاسترداد السابق لم يعد صالحًا."));
    expect(source, contains('ClipboardData(text: nextRecoveryCode)'));
    expect(source, contains('if (!confirmedSaved)'));
    expect(source, contains("'العودة لتسجيل الدخول'"));
  });
}
