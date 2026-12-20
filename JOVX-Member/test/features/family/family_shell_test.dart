import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_family_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_get_card_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_shell_strings.dart';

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
    // Owner decision 2026-12-19: one button, «احصل على البطاقة».
    expect(find.text(JovxGetCardStrings.familyBody), findsOneWidget);
    expect(find.byKey(const Key('get-card-whatsapp')), findsOneWidget);
    expect(find.byKey(const Key('family-buy-card')), findsNothing);
    expect(find.text(JovxShellStrings.watchEarnComingSoon), findsNothing);
    await closeApp(t);
  });

  testWidgets('the bar «watch and earn» gives a visitor the get-your-card sheet', (t) async {
    final controller = ShellTestController(signedIn: false);
    addTearDown(controller.dispose);
    final shell = await pumpShell(t, controller: controller);
    shell.announceWatchEarn();
    await settle(t);
    expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
    expect(
      find.text(JovxGetCardStrings.visitorBody(JovxShellStrings.watchEarnLabel)),
      findsOneWidget,
    );
    expect(find.byKey(const Key('get-card-whatsapp')), findsOneWidget);
    expect(find.byKey(const Key('guest-gate-activate')), findsNothing);
    expect(find.byKey(const Key('guest-gate-sign-in')), findsNothing);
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
}
