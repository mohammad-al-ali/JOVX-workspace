import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Home V3 routes major destinations through the persistent shell', () {
    final shell = File('lib/core/router/app_shell.dart').readAsStringSync();
    final home = File('lib/features/home/presentation/home_screen.dart').readAsStringSync();

    expect(shell, contains('HomeScreen('));
    expect(shell, contains('onSelectTab: _select'));
    expect(home, contains('final ValueChanged<int>? onSelectTab;'));
    expect(home, contains('onProfileTap: () => widget.onSelectTab?.call(4)'));
    expect(home, contains('onSeeAll: () => widget.onSelectTab?.call(1)'));
  });

  test('store and partners remain controller-driven shell pages', () {
    final shell = File('lib/core/router/app_shell.dart').readAsStringSync();
    expect(shell, contains('PartnersScreen('));
    expect(shell, contains('StoreScreen(controller: widget.controller)'));
  });
}
