import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/router/app_shell.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_premium_bottom_nav.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_screen.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_screen.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_screen.dart';

class GuestController extends JovxController {
  @override Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override Future<void> loadExperience({bool force = false}) async {}
  @override Future<void> refreshPointsBalance() async {}
  @override Future<void> refreshMember() async {}
}

void main() {
  testWidgets('all four member tabs open and remain usable when guest data is unavailable', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = GuestController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(home: AppShell(controller: controller)));
    await tester.pump(const Duration(seconds: 1));
    for (var index = 0; index < shellTabCount; index++) {
      tester.widget<JovxPremiumBottomNav>(find.byType(JovxPremiumBottomNav)).onSelected(index);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.state<JovxAppShellState>(find.byType(AppShell)).currentIndex, index);
      expect(tester.takeException(), isNull, reason: 'tab $index');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
    expect(tester.takeException(), isNull);
  });

  Future<JovxAppShellState> pumpShell(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = GuestController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: AppShell(key: jovxAppShellKey, controller: controller)),
    );
    await tester.pump(const Duration(seconds: 1));
    return tester.state<JovxAppShellState>(find.byType(AppShell));
  }

  Future<void> closeShell(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  testWidgets('the shell bar has four destinations and no watch-and-earn tab', (
    tester,
  ) async {
    await pumpShell(tester);
    final nav = find.byType(JovxPremiumBottomNav);
    // Home, Partners and Store tabs, plus the card button.
    expect(
      find.descendant(of: nav, matching: find.byType(InkWell)),
      findsNWidgets(3),
    );
    expect(find.byKey(const Key('nav-card-button')), findsOneWidget);
    for (final label in ['الرئيسية', 'الشركاء', 'المتجر', 'بطاقتي']) {
      expect(
        find.descendant(of: nav, matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.text('شاهد واربح'), findsNothing);
    expect(shellTabCount, 4);
    await closeShell(tester);
  });

  testWidgets('the avatar on Home opens Profile and the bar stays', (
    tester,
  ) async {
    final shell = await pumpShell(tester);
    expect(shell.currentIndex, homeTabIndex);
    expect(find.byType(ProfileScreen), findsNothing);

    await tester.tap(find.byTooltip('الحساب'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(JovxPremiumBottomNav), findsOneWidget);

    // Back closes Profile and stays on the tab it was opened from.
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProfileScreen), findsNothing);
    expect(shell.currentIndex, homeTabIndex);
    expect(tester.takeException(), isNull);
    await closeShell(tester);
  });

  testWidgets('the card page opens Profile through the shell, and tabs still work', (
    tester,
  ) async {
    final shell = await pumpShell(tester);
    tester
        .widget<JovxPremiumBottomNav>(find.byType(JovxPremiumBottomNav))
        .onSelected(cardTabIndex);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(shell.currentIndex, cardTabIndex);

    // A guest's card page has no avatar button; the shell wires the callback.
    final card = tester.widget<CardScreen>(find.byType(CardScreen));
    expect(card.onOpenProfile, isNotNull);
    card.onOpenProfile!();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProfileScreen), findsOneWidget);

    // A tab button leaves Profile and selects that tab.
    tester
        .widget<JovxPremiumBottomNav>(find.byType(JovxPremiumBottomNav))
        .onSelected(2);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProfileScreen), findsNothing);
    expect(shell.currentIndex, 2);
    expect(tester.takeException(), isNull);
    await closeShell(tester);
  });

  testWidgets('the offers push action opens the Store by biggest discount', (
    tester,
  ) async {
    final shell = await pumpShell(tester);
    final context = tester.element(find.byType(AppShell));
    final controller = tester.widget<AppShell>(find.byType(AppShell)).controller;

    bool? opened;
    unawaited(
      openNotificationPayload(context, controller, {'action_type': 'offers'})
          .then((value) => opened = value),
    );
    // The shell's tab request settles on fake-async timers.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(opened, isTrue);
    expect(shell.currentIndex, 2);
    // The Store took the request, as it does for Home's "view all".
    expect(StoreScreen.biggestDiscountRequest.value, isFalse);
    await closeShell(tester);
  });

  testWidgets('retired push actions open nothing', (tester) async {
    final shell = await pumpShell(tester);
    final context = tester.element(find.byType(AppShell));
    final controller = tester.widget<AppShell>(find.byType(AppShell)).controller;

    for (final action in [
      'grocery_order',
      'grocery_orders',
      'order',
      'prize',
      'rewards',
      'watch',
      'rewarded_watch',
    ]) {
      expect(
        await openNotificationPayload(context, controller, {
          'action_type': action,
        }),
        isFalse,
        reason: action,
      );
    }
    expect(shell.currentIndex, homeTabIndex);
    expect(find.byType(ProfileScreen), findsNothing);
    await closeShell(tester);
  });

  testWidgets('a request for the removed fifth tab is refused', (tester) async {
    final shell = await pumpShell(tester);
    shell.selectExternalTab(shellTabCount);
    await tester.pump();
    expect(shell.currentIndex, homeTabIndex);
    expect(await requestJovxShellTab(shellTabCount), isFalse);
    expect(tester.takeException(), isNull);
    await closeShell(tester);
  });

  testWidgets('the bottom bar stays under a page opened from a tab', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = GuestController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: AppShell(controller: controller)),
    );
    await tester.pump(const Duration(seconds: 1));

    // Any page a tab opens goes through the nearest navigator.
    final tabContext = tester.element(find.byType(IndexedStack).first);
    Navigator.of(tabContext).push<void>(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: Center(child: Text('pushed-page'))),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('pushed-page'), findsOneWidget);
    expect(find.byType(JovxPremiumBottomNav), findsOneWidget);

    // A tab button leaves the page and selects that tab.
    tester
        .widget<JovxPremiumBottomNav>(find.byType(JovxPremiumBottomNav))
        .onSelected(1);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('pushed-page'), findsNothing);
    expect(tester.state<JovxAppShellState>(find.byType(AppShell)).currentIndex, 1);

    // System back closes a page before it leaves the tab.
    Navigator.of(tester.element(find.byType(IndexedStack).first)).push<void>(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: Center(child: Text('second'))),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('second'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('second'), findsNothing);
    expect(tester.state<JovxAppShellState>(find.byType(AppShell)).currentIndex, 1);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });
}
