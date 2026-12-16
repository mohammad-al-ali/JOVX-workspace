import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notification navigation stays ahead of tracking and store network work', () {
    final main = File('lib/main.dart').readAsStringSync();
    final push = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();

    expect(
      main,
      contains('JovxNotificationPushService.instance.initialize'),
    );
    expect(main, contains("'controller_boot'"));
    expect(main, contains('controller.boot,'));

    final navigationIndex = push.indexOf(
      'final navigated = await openNotificationPayload',
    );
    final backgroundTrackingIndex = push.indexOf(
      'unawaited(_recordTapInBackground',
    );
    expect(navigationIndex, greaterThanOrEqualTo(0));
    expect(backgroundTrackingIndex, greaterThan(navigationIndex));
    // The bell asks for its count only after the tap was stored as read.
    final readIndex = push.indexOf('await repository.markRead(notificationId)');
    expect(readIndex, greaterThan(backgroundTrackingIndex));
    expect(push.indexOf('incomingRevision.value++', readIndex), greaterThan(readIndex));

    expect(push, contains('unawaited(_finishBackgroundInitialization'));
    // No old Store state is warmed for a notification any more.
    expect(push, isNot(contains('store.initialize()')));
    // A product notification opens the Store tab: the old product page with
    // its cart is retired (owner, 2026-12-07).
    expect(push, contains("if (action == 'product') return _openShellTab(context, 2);"));
    expect(push, isNot(contains('StoreProductScreen')));
  });
}
