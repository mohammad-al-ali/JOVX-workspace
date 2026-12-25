import 'package:flutter/material.dart';

import 'jovx_colors.dart';
import 'jovx_component_metrics.dart';
import 'jovx_spacing.dart';

/// The looks of a pair of buttons, on a product's sheet and page and in a
/// confirmation: one filled button leads, the others are outlined in the same
/// green. The shape and the words' style come from the theme.
abstract final class JovxButtonStyles {
  static const _size = Size(
    JovxComponentMetrics.touchTarget,
    JovxComponentMetrics.buttonHeight,
  );
  static const _padding = EdgeInsets.symmetric(
    horizontal: JovxSpacing.sm,
    vertical: JovxSpacing.xs,
  );

  static final primary = FilledButton.styleFrom(
    backgroundColor: JovxColors.brandForest,
    foregroundColor: JovxColors.white,
    minimumSize: _size,
    padding: _padding,
    iconSize: 20,
  );

  /// [primary] in red, for a step to stop at (signing out).
  static final destructive = primary.copyWith(
    backgroundColor: const WidgetStatePropertyAll(JovxColors.error),
  );

  static final secondary = OutlinedButton.styleFrom(
    backgroundColor: JovxColors.white,
    foregroundColor: JovxColors.brandForest,
    side: const BorderSide(color: JovxColors.brandForest),
    minimumSize: _size,
    padding: _padding,
    iconSize: 20,
  );
}
