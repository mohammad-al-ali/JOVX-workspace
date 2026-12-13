import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partner sign-in has no forced first-login PIN step any more', () {
    final login = File('lib/features/partner_mode/presentation/partner_login_screen.dart').readAsStringSync();
    final repo = File('lib/features/partner_mode/data/partner_repository.dart').readAsStringSync();
    expect(login, contains('PartnerScreenIntro'));
    expect(login, isNot(contains('PartnerPinSetupScreen')));
    expect(repo, isNot(contains('requires_pin_change')));
    expect(repo, isNot(contains('setup_token')));
    expect(File('lib/features/partner_mode/presentation/partner_pin_setup_screen.dart').existsSync(), isFalse);
  });

  test('partner order polling runs only while screen is active', () {
    final orders = File('lib/features/partner_mode/presentation/partner_store_orders_screen.dart').readAsStringSync();
    expect(orders, contains('WidgetsBindingObserver'));
    expect(orders, contains('ModalRoute.of(context)?.isCurrent'));
    expect(orders, contains('AppLifecycleState.resumed'));
    expect(orders, contains('Duration(seconds: 30)'));
  });

  test('stale refresh session is cleared but network timeout is not treated as logout', () {
    final api = File('lib/core/network/jovx_api.dart').readAsStringSync();
    expect(api, contains("error.code == 'SESSION_REFRESH_FAILED'"));
    expect(api, contains('await _sessions.clearPartner()'));
    expect(api, contains("throw JovxApiException('NETWORK_TIMEOUT')"));
  });
}
