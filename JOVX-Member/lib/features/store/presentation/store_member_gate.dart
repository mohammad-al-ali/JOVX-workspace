import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/widgets/jovx_dialogs.dart';

/// Sends a guest/non-member back to the real member sign-in gate without
/// discarding local Store convenience state such as the cart.
Future<void> requireStoreMemberLogin(
  BuildContext context,
  JovxController controller,
) async {
  if (controller.loggedIn) return;

  final go = await showJovxConfirm(
    context,
    title: 'تسجيل الدخول مطلوب',
    body: 'هذه الوظيفة متاحة لحساب عضو JOVX. سلتك محفوظة ولن تضيع.',
    confirmText: 'تسجيل الدخول',
  );
  if (!go || !context.mounted) return;

  Navigator.of(context).popUntil((route) => route.isFirst);
  if (controller.guest) {
    controller.leaveGuest();
  } else {
    await controller.logout();
  }
}
