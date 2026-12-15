import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_product_strings.dart';

/// A small label over a product's picture: the discount, «غير متوفر حالياً».
class ProductBadge extends StatelessWidget {
  final String label;
  final Color background, foreground;

  /// Digits and signs read left to right (the discount «21%»).
  final bool ltr;

  const ProductBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.ltr = false,
  });

  /// The badge of a product that is sold out for now.
  const ProductBadge.outOfStock({super.key})
    : label = JovxProductStrings.outOfStock,
      background = JovxColors.errorSoft,
      foreground = JovxColors.error,
      ltr = false;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: JovxSpacing.sm,
      vertical: JovxSpacing.xxs,
    ),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(JovxRadii.xs),
    ),
    child: Text(
      label,
      textDirection: ltr ? TextDirection.ltr : null,
      style: JovxTypography.bodyStrong.copyWith(color: foreground),
    ),
  );
}
