import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partner first login flow is hard-gated before session', () {
    final repo = File('lib/features/partner_mode/data/partner_repository.dart').readAsStringSync();
    final login = File('lib/features/partner_mode/presentation/partner_login_screen.dart').readAsStringSync();
    final setup = File('lib/features/partner_mode/presentation/partner_pin_setup_screen.dart').readAsStringSync();
    final endpoints = File('lib/core/network/jovx_endpoints.dart').readAsStringSync();
    expect(endpoints, contains('partner-first-login-pin'));
    expect(repo, contains("data['requires_pin_change'] == true"));
    expect(repo, contains("data['setup_token']"));
    expect(repo, contains('await sessions.clearPartner()'));
    expect(repo, contains("body: {'setup_token': token, 'new_pin': newPin}"));
    expect(login, contains('PartnerPinSetupScreen'));
    expect(setup, contains('await widget.repository.setPermanentPin(value)'));
    expect(setup, contains('await widget.repository.login(widget.phone, value)'));
    expect(setup, contains('canPop: false'));
  });
}
