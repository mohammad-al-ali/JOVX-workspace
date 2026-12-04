import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_partner_rating_strings.dart';

/// "4.3", or "4" for a whole value. Digits are always Western.
String formatRatingValue(double value) {
  final rounded = (value * 10).round() / 10;
  return rounded == rounded.roundToDouble() ? rounded.toStringAsFixed(0) : rounded.toStringAsFixed(1);
}

/// Five stars showing [value] (0 to 5), to the nearest half. Read-only.
///
/// The stars fill from the start of the line, so from the right in Arabic; the
/// half star icon mirrors itself with the text direction.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.value, this.size = 16, this.color});

  final double value;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? JovxColors.warmAccent;
    final shown = value.clamp(0.0, 5.0);
    return Semantics(
      label: JovxPartnerRatingStrings.starsOutOfFive(formatRatingValue(shown)),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var star = 1; star <= 5; star++) Icon(_icon(shown, star), size: size, color: tint),
          ],
        ),
      ),
    );
  }

  static IconData _icon(double value, int star) {
    if (value >= star - 0.25) return Icons.star_rounded;
    if (value >= star - 0.75) return Icons.star_half_rounded;
    return Icons.star_border_rounded;
  }
}

/// Five tappable stars to choose a rating from 1 to 5. [value] 0 means none chosen.
class RatingStarPicker extends StatelessWidget {
  const RatingStarPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.size = 40,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final bool enabled;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var star = 1; star <= 5; star++)
            Semantics(
              selected: star == value,
              child: IconButton(
                key: Key('rating-star-$star'),
                tooltip: JovxPartnerRatingStrings.pickStars(star),
                onPressed: enabled ? () => onChanged(star) : null,
                iconSize: size,
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                color: JovxColors.warmAccent,
                disabledColor: JovxColors.warmAccent.withValues(alpha: 0.5),
                icon: Icon(star <= value ? Icons.star_rounded : Icons.star_border_rounded),
              ),
            ),
        ],
      );
}
