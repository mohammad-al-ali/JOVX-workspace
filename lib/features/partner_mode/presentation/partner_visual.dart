import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerScreenIntro extends StatelessWidget {
  const PartnerScreenIntro({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.icon = Icons.storefront_rounded,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: JovxColors.evergreen,
        borderRadius: BorderRadius.circular(JovxRadii.hero),
        boxShadow: JovxShadows.premiumLift,
      ),
      padding: const EdgeInsets.all(JovxSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: JovxColors.warmSoft,
              borderRadius: BorderRadius.circular(JovxRadii.md),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: JovxColors.evergreen, size: 26),
          ),
          const SizedBox(width: JovxSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: const TextStyle(
                    color: JovxColors.warmAccent,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: .2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFD4DFDA),
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: JovxSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class PartnerSectionTitle extends StatelessWidget {
  const PartnerSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class PartnerMetricCard extends StatelessWidget {
  const PartnerMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.emphasis = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: emphasis ? JovxColors.warmSoft : JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(
          color: emphasis ? const Color(0xFFE5D89B) : JovxColors.lightGray,
        ),
        boxShadow: JovxShadows.softLift,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(
            icon,
            color: emphasis ? JovxColors.evergreen : JovxColors.emerald,
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: JovxColors.evergreen,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: JovxColors.gray,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Responsive, natural-height metrics preserve labels at large text sizes.
class PartnerMetricGrid extends StatelessWidget {
  const PartnerMetricGrid({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final single = constraints.maxWidth < 340 || MediaQuery.textScalerOf(context).scale(14) > 19;
    final width = single ? constraints.maxWidth : (constraints.maxWidth - 10) / 2;
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final child in children) SizedBox(width: width, child: child),
    ]);
  });
}
