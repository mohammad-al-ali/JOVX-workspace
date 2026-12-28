import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';
import '../core/utils/admin_utils.dart';

class AdminStatusChip extends StatelessWidget {
  final String status;
  final String? label;

  const AdminStatusChip(
    this.status, {
    super.key,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final positive = const {
      'active',
      'ready',
      'claimed',
      'published',
      'approved',
      'completed',
      'confirmed',
    }.contains(status);

    final negative = const {
      'blocked',
      'cancelled',
      'terminated',
      'rejected',
      'closed',
      'reversed',
    }.contains(status);

    final color = positive
        ? AdminPalette.success
        : negative
            ? AdminPalette.danger
            : AdminPalette.warning;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius:
            BorderRadius.circular(AdminRadius.pill),
      ),
      child: Text(
        label ?? statusArabic(status),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class AdminFilterStrip extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const AdminFilterStrip({
    super.key,
    required this.children,
    this.spacing = 7,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) SizedBox(width: spacing),
            children[index],
          ],
        ],
      ),
    );
  }
}

class AdminSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const AdminSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final String text;
  final IconData icon;

  const EmptyState(
    this.text, {
    super.key,
    this.icon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 60,
        ),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AdminPalette.greenSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 34,
                color: AdminPalette.emerald,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AdminPalette.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
}

/// The confirm button of an action that stops, deletes or signs out.
final adminDangerButton = FilledButton.styleFrom(
  backgroundColor: AdminPalette.danger,
  foregroundColor: AdminPalette.surface,
);

Future<bool> confirmAdmin(
  BuildContext context, {
  required String title,
  required String body,
  String confirm = 'تأكيد',
  bool destructive = false,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, false),
              child: const Text('رجوع'),
            ),
            FilledButton(
              style: destructive ? adminDangerButton : null,
              onPressed: () =>
                  Navigator.pop(context, true),
              child: Text(confirm),
            ),
          ],
        ),
      ) ??
      false;
}

void showAdminSnack(
  BuildContext context,
  String text, {
  bool error = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor:
          error ? AdminPalette.danger : null,
    ),
  );
}


/// Same visual surface as Member, with one decorative mark and intrinsic height.
class AdminBrandPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  const AdminBrandPanel({super.key, required this.child,
    this.padding = const EdgeInsets.all(22),
    this.borderRadius = const BorderRadius.all(Radius.circular(AdminRadius.hero))});

  @override
  Widget build(BuildContext context) => Material(
    color: AdminPalette.forest,
    borderRadius: borderRadius,
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight, end: Alignment.bottomLeft,
          colors: [AdminPalette.brandHighlight, AdminPalette.forest, AdminPalette.brandShadow],
          stops: [0, .58, 1],
        ),
      ),
      child: Stack(children: [
        Positioned.fill(child: IgnorePointer(child: ExcludeSemantics(
          child: LayoutBuilder(builder: (context, constraints) {
            final size = (constraints.maxWidth * 1.15).clamp(320.0, 460.0).toDouble();
            return Stack(children: [
              Positioned(left: -size * .23, top: -size * .16,
                child: Opacity(opacity: .085,
                  child: Transform.rotate(angle: -.12,
                    child: Image.asset('assets/branding/notification_mark.png',
                      width: size, height: size, fit: BoxFit.contain,
                      color: AdminPalette.mint, excludeFromSemantics: true))),
              ),
            ]);
          }),
        ))),
        Padding(padding: padding, child: child),
      ]),
    ),
  );
}
