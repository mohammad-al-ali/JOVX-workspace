import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';

/// One titled card of a form or a file page: an icon, a title, then its rows.
class AdminFormSection extends StatelessWidget {
  const AdminFormSection({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.subtitle,
    this.trailing,
    this.tone = AdminPalette.forest,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  /// The colour of the icon and its soft circle.
  final Color tone;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AdminSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: .10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: tone),
              ),
              const SizedBox(width: AdminSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    if (subtitle != null)
                      Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AdminSpace.sm),
          ...children,
        ],
      ),
    ),
  );
}

/// A label and its value on one line; the value takes the rest of the row.
class AdminFactRow extends StatelessWidget {
  const AdminFactRow(this.label, this.value, {super.key, this.ltr = false, this.trailing});

  final String label;
  final String value;

  /// Numbers and phones read left to right.
  final bool ltr;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AdminSpace.xxs),
    child: Row(
      children: [
        Text(label, style: const TextStyle(color: AdminPalette.muted)),
        const SizedBox(width: AdminSpace.md),
        Expanded(
          child: Text(
            value,
            // The page is right-to-left: its end is the left edge.
            textAlign: ltr ? TextAlign.left : TextAlign.end,
            textDirection: ltr ? TextDirection.ltr : null,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// A tappable line of a section: what it is, its value, and that it opens.
class AdminLinkRow extends StatelessWidget {
  const AdminLinkRow({
    super.key,
    required this.icon,
    required this.label,
    this.note,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String? note;

  /// Null while the action is not offered (an action already runs).
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null
        ? AdminPalette.muted
        : (danger ? AdminPalette.danger : AdminPalette.forest);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      enabled: onTap != null,
      onTap: onTap,
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
      subtitle: note == null ? null : Text(note!),
      trailing: const Icon(Icons.chevron_right, color: AdminPalette.muted),
    );
  }
}

