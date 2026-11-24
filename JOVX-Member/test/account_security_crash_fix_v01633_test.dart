import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('security dialog owns its PIN controller and uses Arabic recovery copy', () {
    final source = File(
      'lib/features/account/presentation/account_security_screen.dart',
    ).readAsStringSync();

    expect(source, contains('class _CurrentPinDialog extends StatefulWidget'));
    expect(source, contains('controller.dispose();'));
    expect(source, isNot(contains('pinController.dispose();')));
    expect(source, contains("'إنشاء رمز استرداد جديد'"));
    expect(source, contains("'إعادة تعيين رمز PIN'"));
    expect(source, contains("copied ? 'تم النسخ' : 'نسخ الرمز'"));
  });
}
