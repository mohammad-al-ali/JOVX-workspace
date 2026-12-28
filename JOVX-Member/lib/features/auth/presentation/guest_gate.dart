import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_guest_gate_strings.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../../core/widgets/jovx_gate_sheet.dart';
import '../../card/presentation/card_activation_screen.dart';
import 'login_screen.dart';

/// Opens the sign-in screen on top of the current page. The visitor stays a
/// guest until a sign-in succeeds (the sign-in screen then returns to the
/// first route, which is the signed-in shell); backing out leaves him on the
/// page he was on, still a guest.
Future<void> openGuestSignIn(
  NavigatorState navigator,
  JovxController controller,
) => navigator.push<void>(
  MaterialPageRoute(
    builder: (_) => Directionality(
      textDirection: controller.appLanguage.textDirection,
      child: LoginScreen(controller: controller),
    ),
  ),
);

/// Opens the card activation screen on top of the current page. Backing out
/// ends on the page the visitor was on. A finished activation does not sign him
/// in (owner decision 2026-12-17): its «back to sign-in» button closes it and
/// the sign-in screen opens on top of the same page.
Future<void> openGuestCardActivation(
  NavigatorState navigator,
  JovxController controller, {
  /// Replaces the activation screen (tests, and callers with their own).
  WidgetBuilder? activationBuilder,
}) async {
  final activated = await navigator.push<bool>(
    MaterialPageRoute(
      builder: (context) => Directionality(
        textDirection: jovxTextDirection,
        child: activationBuilder?.call(context) ?? CardActivationScreen(),
      ),
    ),
  );
  if (activated == true && navigator.mounted) {
    await openGuestSignIn(navigator, controller);
  }
}

/// The two buttons of every visitor gate: [JovxGuestGateStrings.activateCard]
/// (filled) and [JovxGuestGateStrings.signIn]. [closeSheet] pops the sheet
/// they sit in.
List<JovxGateAction> guestGateActions(
  JovxController controller, {
  bool closeSheet = true,
}) => [
  JovxGateAction(
    key: const Key('guest-gate-activate'),
    label: JovxGuestGateStrings.activateCard,
    filled: true,
    onPressed: (context) {
      final navigator = Navigator.of(context, rootNavigator: true);
      if (closeSheet) navigator.pop();
      openGuestCardActivation(navigator, controller);
    },
  ),
  JovxGateAction(
    key: const Key('guest-gate-sign-in'),
    label: JovxGuestGateStrings.signIn,
    onPressed: (context) {
      final navigator = Navigator.of(context, rootNavigator: true);
      if (closeSheet) navigator.pop();
      openGuestSignIn(navigator, controller);
    },
  ),
];

/// The one sheet every member-only action opens for a visitor.
Future<void> showGuestGateSheet(
  BuildContext context, {
  required JovxController controller,
}) => showJovxGateSheet(
  context,
  title: JovxGuestGateStrings.sheetTitle,
  body: JovxGuestGateStrings.sheetBody,
  actions: guestGateActions(controller),
);

/// True when the account may go on. For a visitor it opens the gate sheet and
/// returns false.
bool requireMemberOrGate(BuildContext context, JovxController controller) {
  if (controller.loggedIn) return true;
  showGuestGateSheet(context, controller: controller);
  return false;
}
