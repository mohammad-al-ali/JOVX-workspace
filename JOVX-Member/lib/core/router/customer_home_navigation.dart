import 'package:flutter/material.dart';

/// Shared destination for leaving partner routes or signing out of a member account.
class CustomerHomeNavigation extends InheritedWidget {
  final VoidCallback onHome;
  final VoidCallback onLogin;
  const CustomerHomeNavigation({
    super.key,
    required this.onHome,
    required this.onLogin,
    required super.child,
  });
  static void goHome(BuildContext context) {
    final scope = context
        .getInheritedWidgetOfExactType<CustomerHomeNavigation>();
    if (scope != null) {
      scope.onHome();
    } else {
      Navigator.of(
        context,
        rootNavigator: true,
      ).popUntil((route) => route.isFirst);
    }
  }

  static void goLogin(BuildContext context) {
    final scope = context
        .getInheritedWidgetOfExactType<CustomerHomeNavigation>();
    if (scope != null) scope.onLogin();
  }

  @override
  bool updateShouldNotify(CustomerHomeNavigation oldWidget) =>
      onHome != oldWidget.onHome || onLogin != oldWidget.onLogin;
}
