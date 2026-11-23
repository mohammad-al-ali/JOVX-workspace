import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notification shell routing waits for and confirms AppShell', () {
    final shell = File('lib/core/router/app_shell.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();
    final push = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();

    expect(shell, contains('GlobalKey<JovxAppShellState> jovxAppShellKey'));
    expect(shell, contains('Future<bool> requestJovxShellTab(int tabIndex)'));
    expect(shell, contains('mountedState.currentIndex == tabIndex'));
    expect(shell, contains('void selectExternalTab(int next)'));
    expect(main, contains('child: AppShell('));
    expect(main, contains('key: jovxAppShellKey'));
    expect(main, contains('controller: controller')); 
    expect(push, contains('return requestJovxShellTab(tabIndex);'));
    expect(shell, isNot(contains('jovxShellCommand')));
  });
}
