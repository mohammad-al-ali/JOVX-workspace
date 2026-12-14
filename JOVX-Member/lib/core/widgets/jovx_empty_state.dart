import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_radius.dart';

/// Bordered card shown when a list has nothing to display yet.
///
/// The [subtitle] is optional: an empty state that is one line ("no
/// transactions yet") passes only a [title].
class JovxEmptyState extends StatelessWidget {
  const JovxEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.iconSize = 38,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Container(
      padding: const EdgeInsetsDirectional.all(24),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        children: [
          Icon(icon, size: iconSize, color: JovxColors.emerald),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
