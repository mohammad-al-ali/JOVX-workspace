import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the security screen has one PIN section and no recovery-code rotation', () {
    final source = File(
      'lib/features/account/presentation/account_security_screen.dart',
    ).readAsStringSync();

    expect(source, contains('JovxSecurityStrings.changePinTitle'));
    expect(source, contains('ChangePinScreen('));
    expect(source, isNot(contains('rotateRecovery')));
    expect(source, isNot(contains('PinRecoveryScreen')));
    expect(source, isNot(contains('_CurrentPinDialog')));
  });
}
