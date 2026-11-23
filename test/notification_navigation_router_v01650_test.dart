import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notification router covers every admin destination', () {
    final source = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();

    for (final action in <String>[
      "action == 'home'",
      "action == 'partner'",
      "action == 'offer'",
      "action == 'product'",
      "action == 'order'",
      "action == 'prize'",
      "action == 'membership'",
      "action == 'store'",
      "action == 'support'",
      "action == 'none'",
    ]) {
      expect(source, contains(action), reason: 'Missing notification route: $action');
    }
  });

  test('home destination switches the real app shell tab', () {
    final shell = File('lib/core/router/app_shell.dart').readAsStringSync();
    final service = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();

    expect(shell, contains('requestJovxShellTab'));
    expect(shell, contains('Future<bool> requestJovxShellTab(int tabIndex)'));
    expect(shell, isNot(contains('jovxShellCommand')));
    expect(service, contains('return _openShellTab(context, 0)'));
    expect(service, contains('navigator.popUntil((route) => route.isFirst)'));
  });

  test('cold start taps are retried until navigator is ready', () {
    final source = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();

    expect(source, contains('_schedulePendingDrain'));
    expect(source, contains('pendingDrainScheduled'));
    expect(source, contains("Duration(milliseconds: 250)"));
    expect(source, contains('pendingOpenedPayload = Map<String, dynamic>.from(data)'));
  });

  test('destination opened analytics require a successful navigation', () {
    final service = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();
    final screen = File(
      'lib/features/notifications/presentation/notifications_screen.dart',
    ).readAsStringSync();

    expect(service, contains('final navigated = await openNotificationPayload'));
    expect(service, contains('if (!navigated) return;'));
    expect(service, contains("eventType: 'destination_opened'"));
    expect(screen, contains('final navigated = await openNotificationPayload'));
    expect(screen, contains('if (navigated)'));
  });
}
