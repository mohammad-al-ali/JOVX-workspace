import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/app_update/presentation/installed_version.dart';

void main() {
  test('people read the version without its build number', () {
    expect(shortVersion('1.0.0+2061'), '1.0.0');
    expect(shortVersion('1.2.3'), '1.2.3');
  });
}
