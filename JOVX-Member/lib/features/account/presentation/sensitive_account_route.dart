import 'package:flutter/material.dart';

/// Opens a sensitive account page (the PIN change, the account deletion) on
/// the app's root navigator, so it covers the shell: no bottom bar and none of
/// the top bar's two icons (owner request 2026-12-15). A page it opens in turn
/// uses the same navigator, so it has neither bar either.
///
/// Back pops this page and shows the page below it unchanged. A flow that
/// ends by signing out (the PIN change) must also close it: the shell it
/// covers is not what closes it.
Future<T?> pushSensitiveAccountPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context, rootNavigator: true).push<T>(
      MaterialPageRoute<T>(builder: (_) => page),
    );
