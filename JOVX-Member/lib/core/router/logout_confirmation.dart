import 'package:flutter/material.dart';
import '../widgets/jovx_dialogs.dart';

final _openLogoutDialogs = <NavigatorState>{};
Future<bool> confirmLogout(BuildContext context) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  if (!_openLogoutDialogs.add(navigator)) return false;
  try {
    return await showJovxConfirm(context, title: 'تسجيل الخروج؟', body: 'ستعود إلى شاشة تسجيل الدخول الأساسية.', confirmText: 'تسجيل الخروج', cancelText: 'البقاء في التطبيق');
  } finally {
    _openLogoutDialogs.remove(navigator);
  }
}
