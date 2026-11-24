import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partner activation records the chosen PIN as permanent', () {
    final source = File(
      'backend_snapshots/current/internal-partner-activate-v5/index.ts',
    ).readAsStringSync();

    expect(source, contains("partner_pin_state:'permanent'"));
    expect(source, contains('partner_pin_changed_at:activatedAt'));
    expect(source, contains('pin_changed_at:activatedAt'));
    expect(source, contains('service_claim_partner_activation'));
    expect(source, contains("p_bucket:'partner_activation_phone'"));
    expect(source, contains("p_bucket:'partner_activation_ip'"));
  });
}
