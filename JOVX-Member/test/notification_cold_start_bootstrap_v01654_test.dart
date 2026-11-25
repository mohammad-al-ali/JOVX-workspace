import 'dart:io';

void main() {
  final mainSource = File('lib/main.dart').readAsStringSync();
  final shellSource = File('lib/core/router/app_shell.dart').readAsStringSync();
  final pushSource = File(
    'lib/features/notifications/services/notification_push_service.dart',
  ).readAsStringSync();

  assert(mainSource.contains('void main()'));
  assert(mainSource.contains('runApp(UncontrolledProviderScope(container: appContainer, child: JovxApp(controller: controller)))'));
  assert(mainSource.contains('JovxNotificationPushService.instance.initialize'));
  assert(
    mainSource.indexOf('runApp(UncontrolledProviderScope(container: appContainer, child: JovxApp(controller: controller)))') <
        mainSource.indexOf('JovxNotificationPushService.instance.initialize'),
  );

  assert(pushSource.contains('await Firebase.initializeApp();'));
  assert(pushSource.contains('getInitialMessage()'));
  assert(pushSource.contains('seedJovxShellTabFromNotificationPayload'));

  assert(shellSource.contains('jovxShellTabForNotificationPayload'));
  assert(shellSource.contains("'store' || 'product' || 'order' || 'orders' => 2"));
  assert(shellSource.contains('index = _pendingJovxShellTab ?? 0;'));
  assert(shellSource.contains('activeIndex = ValueNotifier<int>(index);'));
  assert(shellSource.contains('pages[index] = _createPage(index);'));

  assert(pushSource.contains('Map<String, dynamic>? initialOpenedPayload'));
  assert(pushSource.contains('if (initialOpenedPayload != null)'));
  assert(pushSource.contains('_handlePayload(initialPayload, controller, navigatorKey)'));
}
