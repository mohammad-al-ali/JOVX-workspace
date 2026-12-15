import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What the member shell offers to the pages inside its navigator: the two
/// icons of the top bar (account and notifications) and what they show.
///
/// The shell places it above its nested navigator. A top bar shows the two
/// icons only when it finds this scope, so a page pushed on the root navigator
/// (sign-in, partner mode, the PIN and account-deletion pages) shows none, with
/// no flag on the page, and one page (a legal document, say) is right in both
/// places.
class MemberShellScope extends InheritedWidget {
  const MemberShellScope({
    super.key,
    required this.openProfile,
    required this.openNotifications,
    required this.avatarUrl,
    required this.unreadCount,
    required super.child,
  });

  /// Opens the account page, unless it is already the page on top.
  final VoidCallback openProfile;

  /// Opens the notifications page, unless it is already the page on top; a
  /// guest gets a notice instead.
  final VoidCallback openNotifications;

  /// The member's picture, empty when there is none.
  final ValueListenable<String> avatarUrl;

  /// The number the bell shows.
  final ValueListenable<int> unreadCount;

  /// The scope above [context], or null outside the shell.
  static MemberShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MemberShellScope>();

  @override
  bool updateShouldNotify(MemberShellScope oldWidget) =>
      openProfile != oldWidget.openProfile ||
      openNotifications != oldWidget.openNotifications ||
      avatarUrl != oldWidget.avatarUrl ||
      unreadCount != oldWidget.unreadCount;
}
