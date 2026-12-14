import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';

/// The one page frame: app bar with [title] and [actions], the [body], an
/// optional pull-to-refresh and an optional [bottom] area.
///
/// With [onRefresh] the [body] is wrapped in a `RefreshIndicator`, so the body
/// must be a scrollable. Give it `AlwaysScrollableScrollPhysics` so a short
/// list can still be pulled. Loading, error and empty states are plain
/// widgets in the body (`AdminLoadingView`, `AdminErrorView`, `EmptyState`).
///
/// [bottom] sits under the body inside a `SafeArea` (an action bar, a pager).
class AdminPageScaffold extends StatelessWidget {
  const AdminPageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.onRefresh,
    this.bottom,
  });

  /// Padding of a list body: the same gutters as the Support and Store
  /// screens.
  static const listPadding = EdgeInsetsDirectional.fromSTEB(
    AdminSpace.sm,
    AdminSpace.xs,
    AdminSpace.sm,
    AdminSpace.lg,
  );

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: refresh == null
          ? body
          : RefreshIndicator(onRefresh: refresh, child: body),
      bottomNavigationBar: bottom == null ? null : SafeArea(child: bottom!),
    );
  }
}
