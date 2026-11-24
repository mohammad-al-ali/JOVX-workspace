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

class AdminHero extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final String? badge;

  const AdminHero({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return AdminBrandPanel(
        padding: const EdgeInsets.all(22),
        child: Stack(
        children: [
          PositionedDirectional(
            top: -52,
            end: -40,
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AdminPalette.gold
                      .withValues(alpha: .18),
                  width: 24,
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AdminPalette.surface
                      .withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(
                    AdminRadius.medium,
                  ),
                ),
                child: Icon(
                  icon,
                  color: AdminPalette.gold,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: const TextStyle(
                        color: AdminPalette.onBrandMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: const TextStyle(
                        color: AdminPalette.surface,
                        fontSize: 26,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AdminPalette.onBrandMuted,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AdminPalette.gold,
                          borderRadius:
                              BorderRadius.circular(
                            AdminRadius.pill,
                          ),
                        ),
                        child: Text(
                          badge!,
                          style: const TextStyle(
                            color: AdminPalette.forest,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool highlight;

  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: highlight
                    ? AdminPalette.goldSoft
                    : AdminPalette.greenSoft,
                borderRadius: BorderRadius.circular(
                  AdminRadius.small,
                ),
              ),
              child: Icon(
                icon,
                size: 19,
                color: highlight
                    ? AdminPalette.warning
                    : AdminPalette.emerald,
              ),
            ),
            const Spacer(),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                color: AdminPalette.forest,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
            ),
          ],
        ),
      ),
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

Future<bool> confirmAdmin(
  BuildContext context, {
  required String title,
  required String body,
  String confirm = 'تأكيد',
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
  const AdminBrandPanel({super.key, required this.child,
    this.padding = const EdgeInsets.all(22)});

  @override
  Widget build(BuildContext context) => Material(
    color: AdminPalette.forest,
    borderRadius: BorderRadius.circular(AdminRadius.hero),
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
