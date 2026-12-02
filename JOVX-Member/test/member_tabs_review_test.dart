import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/router/app_shell.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_premium_bottom_nav.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';

class GuestController extends JovxController {
  @override Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override Future<void> loadExperience({bool force = false}) async {}
  @override Future<void> refreshPointsBalance() async {}
  @override Future<void> refreshMember() async {}
}

void main() {
  testWidgets('all five member tabs open and remain usable when guest data is unavailable', (tester) async {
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
    for (var index = 0; index < 5; index++) {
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
