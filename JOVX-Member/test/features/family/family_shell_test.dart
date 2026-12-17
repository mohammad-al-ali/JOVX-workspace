import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_family_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_shell_strings.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_screen.dart';

import '../member_bar/member_bar_harness.dart';

/// A signed-in account that is a family member (no network).
class _FamilyShellController extends ShellTestController {
  _FamilyShellController() : super(signedIn: true);

  @override
  bool get isFamilyAccount => true;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the bar «watch and earn» is locked for a family member', (t) async {
    final shell = await pumpShell(t, controller: _FamilyShellController());
    shell.announceWatchEarn();
    await settle(t);
    expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsOneWidget);
    expect(find.byKey(const Key('family-buy-card')), findsOneWidget);
    expect(find.text(JovxShellStrings.watchEarnComingSoon), findsNothing);
    await closeApp(t);
  });

  testWidgets('the holder keeps «coming soon» on «watch and earn»', (t) async {
    final controller = ShellTestController(signedIn: true);
    addTearDown(controller.dispose);
    final shell = await pumpShell(t, controller: controller);
    shell.announceWatchEarn();
    await settle(t);
    expect(find.text(JovxShellStrings.watchEarnComingSoon), findsOneWidget);
    expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsNothing);
    await closeApp(t);
  });

  testWidgets('the notification preferences icon shows locked for a family member', (t) async {
    mockStorage(t);
    phone(t);
    final controller = _FamilyShellController();
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: NotificationsScreen(controller: controller),
      ),
    );
    await t.pump();
    expect(find.byKey(const Key('notifications-preferences')), findsOneWidget);
    await t.tap(find.byKey(const Key('notifications-preferences')));
    await t.pumpAndSettle();
    expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  });
}
