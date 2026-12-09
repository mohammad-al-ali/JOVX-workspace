import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_store_strings.dart';
import '../../../core/widgets/jovx_dialogs.dart';

/// Asks a guest/non-member to sign in and, on a yes, sends them back to the
/// real member sign-in gate.
Future<void> requireStoreMemberLogin(
  BuildContext context,
  JovxController controller,
) async {
  if (controller.loggedIn) return;

  final go = await showJovxConfirm(
    context,
    title: JovxStoreStrings.loginRequiredTitle,
    body: JovxStoreStrings.loginRequiredBody,
    confirmText: JovxStoreStrings.loginAction,
  );
  if (!go || !context.mounted) return;

  Navigator.of(context).popUntil((route) => route.isFirst);
  if (controller.guest) {
    controller.leaveGuest();
  } else {
    await controller.logout();
  }
}
