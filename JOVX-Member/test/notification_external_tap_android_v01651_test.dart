import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android manifest supports legacy notification click action', () {
    final source = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(source, contains('android:name="FLUTTER_NOTIFICATION_CLICK"'));
    expect(source, contains('android:name="android.intent.category.DEFAULT"'));
  });

  test('deep link router still handles external payload destinations', () {
    final source = File('lib/features/notifications/services/notification_push_service.dart').readAsStringSync();
    expect(source, contains('FirebaseMessaging.onMessageOpenedApp.listen'));
    expect(source, contains('FirebaseMessaging.instance.getInitialMessage()'));
    expect(source, contains('openNotificationPayload'));
    expect(source, contains("action == 'product'"));
    expect(source, contains("action == 'partner'"));
  });
}
