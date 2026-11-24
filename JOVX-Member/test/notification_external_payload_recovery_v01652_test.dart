import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('external push recovery does not default missing destinations to Home', () {
    final source = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();

    expect(source, contains('_recoverDestinationPayload'));
    expect(source, contains("final campaignId = (data['campaign_id'] ?? '')"));
    expect(source, contains("data['action_type'] = recoveredAction"));
    expect(source, contains("_ => '',"));
    expect(source, contains("if (action.isEmpty || action == 'none') return false;"));
    expect(source, isNot(contains("_ => 'home',")));
  });
}
