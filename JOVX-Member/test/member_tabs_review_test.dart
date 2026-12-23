import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_shell_strings.dart';
import 'package:jovx_flutter_clean/core/router/app_shell.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_premium_bottom_nav.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_screen.dart';
import 'package:jovx_flutter_clean/features/points_store/data/api_points_store_repository.dart';
import 'package:jovx_flutter_clean/features/points_store/domain/points_store_repository.dart';
import 'package:jovx_flutter_clean/features/points_store/presentation/my_reservations_screen.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_screen.dart';

class GuestController extends JovxController {
  /// A signed-in account without a member record, for the member's paths.
  bool signedIn = false;
  @override
  bool get loggedIn => signedIn;
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<void> refreshMember() async {}
}

void main() {
  testWidgets(
    'all four member tabs open and remain usable when guest data is unavailable',
    (tester) async {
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
      for (var index = 0; index < shellTabCount; index++) {
        tester
            .widget<JovxPremiumBottomNav>(find.byType(JovxPremiumBottomNav))
            .onSelected(index);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(
          tester.state<JovxAppShellState>(find.byType(AppShell)).currentIndex,
          index,
        );
        expect(tester.takeException(), isNull, reason: 'tab $index');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 20));
      expect(tester.takeException(), isNull);
    },
  );

  Future<JovxAppShellState> pumpShell(
    WidgetTester tester, {
    bool signedIn = false,
  }) async {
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
    final controller = GuestController()..signedIn = signedIn;
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(key: jovxAppShellKey, controller: controller),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return tester.state<JovxAppShellState>(find.byType(AppShell));
  }

  Future<void> closeShell(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  testWidgets('the shell bar has five buttons over four pages', (tester) async {
    await pumpShell(tester);
    final nav = find.byType(JovxPremiumBottomNav);
    // Home, Partners, Store and Watch and earn, plus the card button.
    expect(
      find.descendant(of: nav, matching: find.byType(InkWell)),
      findsNWidgets(4),
    );
    expect(find.byKey(const Key('nav-card-button')), findsOneWidget);
    for (final label in [
      'الرئيسية',
      'الشركاء',
      'المتجر',
      'بطاقتي',
      JovxShellStrings.watchEarnLabel,
    ]) {
      expect(
        find.descendant(of: nav, matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
    }
    // The button has no page behind it.
    expect(shellTabCount, 4);
    await closeShell(tester);
  });

  group('the watch and earn button', () {
    final button = find.descendant(
      of: find.byType(JovxPremiumBottomNav),
      matching: find.text(JovxShellStrings.watchEarnLabel),
    );
    final notice = find.text(JovxShellStrings.watchEarnComingSoon);

    testWidgets('shows the notice, keeps the tab, opens no route', (
      tester,
    ) async {
      final shell = await pumpShell(tester, signedIn: true);
      final haptics = <String?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String?);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final nav = Navigator.of(tester.element(find.byType(IndexedStack).first));
      expect(notice, findsNothing);

      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(notice, findsOneWidget);
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      expect(shell.currentIndex, homeTabIndex);
      expect(nav.canPop(), isFalse);
      expect(find.byType(ProfileScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await closeShell(tester);
    });

    testWidgets('a visitor gets the gate sheet on the card button too', (
      tester,
    ) async {
      await pumpShell(tester);
      await tester.tap(find.byKey(const Key('nav-card-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
      await closeShell(tester);
    });

    testWidgets('a visitor gets the shared gate sheet, not the notice', (
      tester,
    ) async {
      final shell = await pumpShell(tester);
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
      expect(notice, findsNothing);
      expect(shell.currentIndex, homeTabIndex);
      await closeShell(tester);
    });

    testWidgets('on another tab or over a pushed page, nothing changes', (
      tester,
    ) async {
      final shell = await pumpShell(tester, signedIn: true);
      tester
          .widget<JovxPremiumBottomNav>(find.byType(JovxPremiumBottomNav))
          .onSelected(2);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(shell.currentIndex, 2);

      Navigator.of(tester.element(find.byType(IndexedStack).first)).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              const Scaffold(body: Center(child: Text('pushed-page'))),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('pushed-page'), findsOneWidget);

      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(notice, findsOneWidget);
      expect(find.text('pushed-page'), findsOneWidget);
      expect(shell.currentIndex, 2);
      final bar = tester.widget<JovxPremiumBottomNav>(
        find.byType(JovxPremiumBottomNav),
      );
      expect(bar.selectedIndex, 2);
      expect(tester.takeException(), isNull);
      await closeShell(tester);
    });

    testWidgets('a repeated tap keeps one notice and restarts its time', (
      tester,
    ) async {
      await pumpShell(tester, signedIn: true);
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(notice, findsOneWidget);

      // 3 s after the first tap, 1.7 s after the second: still there.
      await tester.pump(const Duration(milliseconds: 1000));
      expect(notice, findsOneWidget);

      // Gone 3 s after the second tap.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(notice, findsNothing);
      expect(tester.takeException(), isNull);
      await closeShell(tester);
    });

    testWidgets(
      'the four real tabs still select, and the notice stays out of the way',
      (tester) async {
        final shell = await pumpShell(tester);
        await tester.tap(button);
        await tester.pump();
        for (var tab = 0; tab < shellTabCount; tab++) {
          tester
              .widget<JovxPremiumBottomNav>(find.byType(JovxPremiumBottomNav))
              .onSelected(tab);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(shell.currentIndex, tab);
        }
        expect(tester.takeException(), isNull);
        await closeShell(tester);
      },
    );

    for (final (width, scale) in [(320.0, 1.3), (320.0, 2.0)]) {
      testWidgets('the shell bar fits $width px at text scale $scale in RTL', (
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
        tester.view.physicalSize = Size(width, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final controller = GuestController()..signedIn = true;
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child!,
              ),
            ),
            home: AppShell(controller: controller),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(notice, findsOneWidget);
        expect(tester.takeException(), isNull);
        await closeShell(tester);
      });
    }
  });

  testWidgets('the avatar on Home opens Profile and the bar stays', (
    tester,
  ) async {
    final shell = await pumpShell(tester);
    expect(shell.currentIndex, homeTabIndex);
    expect(find.byType(ProfileScreen), findsNothing);

    await tester.tap(find.byTooltip(JovxShellStrings.accountTooltip));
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

  testWidgets(
    'the Store page learns the selected tab and resets when it is left',
    (tester) async {
      final shell = await pumpShell(tester);
      final bar = find.byType(JovxPremiumBottomNav);
      void select(int tab) =>
          tester.widget<JovxPremiumBottomNav>(bar).onSelected(tab);
      select(storeTabIndex);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(shell.currentIndex, storeTabIndex);

      final store = tester.widget<StoreScreen>(find.byType(StoreScreen));
      expect(store.tabIndex, storeTabIndex);
      expect(store.activeTab, shell.activeIndex);

      final search = find.byKey(const Key('store-search'));
      await tester.enterText(search, 'قهوة');
      expect(tester.widget<TextField>(search).controller!.text, 'قهوة');

      select(homeTabIndex);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final parked = find.byKey(const Key('store-search'), skipOffstage: false);
      expect(tester.widget<TextField>(parked).controller!.text, isEmpty);
      expect(tester.takeException(), isNull);
      await closeShell(tester);
    },
  );

  testWidgets(
    'the card page opens Profile through the shell bar, and tabs still work',
    (tester) async {
      final shell = await pumpShell(tester);
      tester
          .widget<JovxPremiumBottomNav>(find.byType(JovxPremiumBottomNav))
          .onSelected(cardTabIndex);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(shell.currentIndex, cardTabIndex);

      // The account button of the card page's bar is the shell's.
      await tester.tap(find.byTooltip(JovxShellStrings.accountTooltip));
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
    },
  );

  testWidgets('the offers push action opens the Store by biggest discount', (
    tester,
  ) async {
    final shell = await pumpShell(tester);
    final context = tester.element(find.byType(AppShell));
    final controller = tester
        .widget<AppShell>(find.byType(AppShell))
        .controller;

    bool? opened;
    unawaited(
      openNotificationPayload(context, controller, {
        'action_type': 'offers',
      }).then((value) => opened = value),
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
    final controller = tester
        .widget<AppShell>(find.byType(AppShell))
        .controller;

    for (final action in [
      'grocery_order',
      'grocery_orders',
      'order',
      'prize',
      'watch',
      'watch_earn',
      'rewarded',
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
    expect(Navigator.of(context).canPop(), isFalse);
    await closeShell(tester);
  });

  group('points store notices', () {
    const kinds = [
      'REWARD_RESERVED',
      'REWARD_REMINDER',
      'REWARD_EXPIRED',
      'REWARD_DELIVERED',
      'REWARD_CANCELLED',
    ];
    final original = pointsStoreRepositoryFactory;
    setUp(() => pointsStoreRepositoryFactory = _EmptyReservations.new);
    tearDown(() => pointsStoreRepositoryFactory = original);

    Future<bool> open(WidgetTester tester, Map<String, dynamic> payload) async {
      final context = tester.element(find.byType(AppShell));
      final controller = tester.widget<AppShell>(find.byType(AppShell)).controller;
      bool? opened;
      unawaited(openNotificationPayload(context, controller, payload).then((v) => opened = v));
      for (var i = 0; i < 8 && opened == null; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(seconds: 1));
      return opened ?? false;
    }

    testWidgets('each of the five kinds opens my reservations for the card holder', (tester) async {
      await pumpShell(tester, signedIn: true);
      for (final kind in kinds) {
        // The server's own data: actionType rewards.
        expect(await open(tester, {'kind': kind, 'actionType': 'rewards'}), isTrue, reason: kind);
        expect(find.byType(MyReservationsScreen), findsOneWidget, reason: kind);
        Navigator.of(tester.element(find.byType(MyReservationsScreen))).pop();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(MyReservationsScreen), findsNothing);
        // A payload that carries the kind alone routes the same.
        expect(await open(tester, {'kind': kind}), isTrue, reason: '$kind alone');
        expect(find.byType(MyReservationsScreen), findsOneWidget, reason: '$kind alone');
        Navigator.of(tester.element(find.byType(MyReservationsScreen))).pop();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      await closeShell(tester);
    });

    testWidgets('a visitor has no reservations to open', (tester) async {
      await pumpShell(tester);
      expect(await open(tester, {'action_type': 'rewards'}), isFalse);
      expect(find.byType(MyReservationsScreen), findsNothing);
      await closeShell(tester);
    });

    test('the kinds pick the shell tab and the legacy prize action still opens nothing', () {
      for (final kind in kinds) {
        expect(jovxShellTabForNotificationPayload({'kind': kind}), 0, reason: kind);
      }
      expect(jovxShellTabForNotificationPayload({'action_type': 'rewards'}), 0);
    });
  });

  testWidgets('a request for a fifth tab is refused', (tester) async {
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
        builder: (_) =>
            const Scaffold(body: Center(child: Text('pushed-page'))),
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
    expect(
      tester.state<JovxAppShellState>(find.byType(AppShell)).currentIndex,
      1,
    );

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
    expect(
      tester.state<JovxAppShellState>(find.byType(AppShell)).currentIndex,
      1,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });
}

class _EmptyReservations implements PointsStoreRepository {
  @override
  Future<PointsStoreProductPage> products({int offset = 0, int limit = 20}) async =>
      const PointsStoreProductPage(items: [], hasMore: false);

  @override
  Future<RewardReservation> reserve({required String requestId, required String productId}) =>
      throw UnimplementedError();

  @override
  Future<RewardReservationPage> myReservations({int offset = 0, int limit = 20}) async =>
      const RewardReservationPage(items: [], hasMore: false);
}
