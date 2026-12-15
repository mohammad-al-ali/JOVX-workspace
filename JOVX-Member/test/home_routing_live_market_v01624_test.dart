import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Home V3 routes major destinations through the persistent shell', () {
    final shell = File('lib/core/router/app_shell.dart').readAsStringSync();
    final home = File('lib/features/home/presentation/home_screen.dart').readAsStringSync();

    expect(shell, contains('HomeScreen('));
    expect(shell, contains('onSelectTab: _select'));
    expect(home, contains('final ValueChanged<int>? onSelectTab;'));
    // The account button is the member bar's, wired by the shell's scope.
    expect(shell, contains('openProfile: openProfile'));
    expect(home, isNot(contains('onOpenProfile')));
    // Both partner sections of Home open the partners tab (1): nearby sorted
    // by nearest, featured on the «مميزون» chip.
    expect(home, contains('PartnersScreen.showNearestRequest.value = true;'));
    expect(home, contains('PartnersScreen.showFeaturedRequest.value = true;'));
    expect(home, contains('widget.onSelectTab?.call(1)'));
  });

  test('store and partners remain controller-driven shell pages', () {
    final shell = File('lib/core/router/app_shell.dart').readAsStringSync();
    expect(shell, contains('PartnersScreen('));
    expect(shell, contains('StoreScreen('));
    // Both pages learn the selected tab, to reset when it is left.
    expect(shell, contains('tabIndex: partnersTabIndex'));
    expect(shell, contains('tabIndex: storeTabIndex'));
  });
}
