import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('admin creates owner partner with temporary PIN endpoint', () {
    final r = File('lib/data/admin_repository.dart').readAsStringSync();
    final s = File('lib/features/partners/partners_screen.dart').readAsStringSync();
    expect(r, contains('admin-create-partner-with-pin'));
    expect(r, contains("'temporary_pin': temporaryPin.trim()"));
    expect(r, contains("'phone': phone.trim()"));
    expect(s, contains('PIN مؤقت من 6 أرقام'));
    expect(s, contains("RegExp(r'^\\d{6}\$')"));
    expect(s, contains('سيُطلب من الشريك تغيير هذا PIN إجباريًا عند أول دخول.'));
    expect(s, contains('textDirection: TextDirection.ltr'));
    expect(s, contains("counterText: ''"));
    expect(s, contains('_weakPin'));
    expect(s, contains('الخصم يجب أن يكون بين 0 و100%'));
    expect(File('lib/core/network/admin_api.dart').readAsStringSync(), contains('TEMP_PIN_TOO_WEAK'));
  });
}
