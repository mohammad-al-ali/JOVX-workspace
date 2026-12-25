import 'package:flutter/material.dart';
import '../localization/jovx_sign_out_strings.dart';
import '../widgets/jovx_dialogs.dart';

final _openLogoutDialogs = <NavigatorState>{};
Future<bool> confirmLogout(BuildContext context) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  if (!_openLogoutDialogs.add(navigator)) return false;
  try {
    return await showJovxConfirm(
      context,
      title: JovxSignOutStrings.title,
      body: JovxSignOutStrings.body,
      confirmText: JovxSignOutStrings.confirm,
      cancelText: JovxSignOutStrings.cancel,
      icon: Icons.logout_rounded,
      destructive: true,
    );
  } finally {
    _openLogoutDialogs.remove(navigator);
  }
}
