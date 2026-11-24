import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_radius.dart';

/// Bordered card shown when a list has nothing to display yet.
class JovxEmptyState extends StatelessWidget {
  const JovxEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconSize = 38,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        children: [
          Icon(icon, size: iconSize, color: JovxColors.emerald),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
