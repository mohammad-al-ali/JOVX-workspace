import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';

/// One titled block of a form, so a long form reads as a few short steps.
class AdminFormCard extends StatelessWidget {
  const AdminFormCard({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: AdminSpace.sm),
    child: Padding(
      padding: const EdgeInsets.all(AdminSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AdminSpace.sm),
          ...children,
        ],
      ),
    ),
  );
}

/// The action of a form, held at the bottom of the page.
class AdminPinnedBar extends StatelessWidget {
  const AdminPinnedBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: AdminPalette.surface,
    shape: const Border(top: BorderSide(color: AdminPalette.line)),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AdminSpace.md,
          AdminSpace.xs,
          AdminSpace.md,
          AdminSpace.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
