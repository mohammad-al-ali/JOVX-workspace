import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_typography.dart';

/// A white card of the product page. Every part of the page sits in one, so
/// they read as one list; [title] is its header.
class ProductSectionCard extends StatelessWidget {
  final String? title;
  final List<Widget> children;

  const ProductSectionCard({super.key, this.title, required this.children});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(JovxComponentMetrics.cardPadding),
    decoration: BoxDecoration(
      color: JovxColors.white,
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      border: Border.all(color: JovxColors.lightGray),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          Text(title!, style: JovxTypography.cardTitle),
          const SizedBox(height: JovxSpacing.sm),
        ],
        ...children,
      ],
    ),
  );
}
