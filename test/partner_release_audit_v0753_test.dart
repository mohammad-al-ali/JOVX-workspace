import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partner release audit keeps first-login hard gate and visual parity', () {
    final login = File('lib/features/partner_mode/presentation/partner_login_screen.dart').readAsStringSync();
    final setup = File('lib/features/partner_mode/presentation/partner_pin_setup_screen.dart').readAsStringSync();
    final repo = File('lib/features/partner_mode/data/partner_repository.dart').readAsStringSync();
    expect(login, contains('PartnerScreenIntro'));
    expect(setup, contains('PartnerScreenIntro'));
    expect(setup, contains('canPop: false'));
    expect(repo, contains("data['requires_pin_change'] == true"));
    expect(repo, contains('await sessions.clearPartner()'));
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
