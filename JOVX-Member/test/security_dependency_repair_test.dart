import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/account/presentation/account_security_screen.dart';
import 'package:jovx_flutter_clean/features/auth/presentation/pin_recovery_screen.dart';
import 'package:jovx_flutter_clean/features/auth/data/auth_repository.dart';

void main() {
  test('account security dependency chain compiles', () {
    expect(
      const AccountSecurityScreen(identifier: 'JVX-TEST'),
      isA<AccountSecurityScreen>(),
    );
    expect(
      const PinRecoveryScreen(initialIdentifier: 'JVX-TEST'),
      isA<PinRecoveryScreen>(),
    );
    expect(AuthRepository(), isA<AuthRepository>());
  });
}
