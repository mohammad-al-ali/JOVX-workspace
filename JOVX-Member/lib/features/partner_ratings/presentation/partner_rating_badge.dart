import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_partner_rating_strings.dart';
import 'rating_stars.dart';

/// "★ 4.3 (27)" for a partner card. Draws nothing while the partner has no ratings.
class PartnerRatingBadge extends StatelessWidget {
  const PartnerRatingBadge({
    super.key,
    required this.average,
    required this.count,
    this.compact = false,
    this.starColor = JovxColors.warmAccent,
    this.countColor = JovxColors.gray,
  });

  /// Size of the badge's text before the device's text scale.
  static const fontSize = 12.0;

  /// The line height of the badge's text, as a multiple of its size.
  static const lineHeight = 1.2;

  final double? average;
  final int count;

  /// Smaller text, and no count, for tight places.
  final bool compact;

  /// For a card whose background is not white.
  final Color starColor;
  final Color countColor;

  @override
  Widget build(BuildContext context) {
    final value = average;
    if (count <= 0 || value == null) return const SizedBox.shrink();
    final text = formatRatingValue(value);
    final size = compact ? fontSize - 1 : fontSize;
    return Semantics(
      label: JovxPartnerRatingStrings.badgeLabel(text, count),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, size: size + 3, color: starColor),
            const SizedBox(width: 2),
            Text(
              text,
              textDirection: TextDirection.ltr,
              style: TextStyle(color: JovxColors.ink, fontSize: size, height: lineHeight, fontWeight: FontWeight.w700),
            ),
            if (!compact) ...[
              const SizedBox(width: 3),
              Text(
                '($count)',
                textDirection: TextDirection.ltr,
                style: TextStyle(color: countColor, fontSize: size, height: lineHeight),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The rating as one line of a partner card, under the name: the average with
/// the count. It always takes [heightFor], also for a partner nobody has
/// rated, so cards side by side keep one height; a badge wider than the card
/// shrinks to fit.
class PartnerRatingLine extends StatelessWidget {
  const PartnerRatingLine({
    super.key,
    required this.average,
    required this.count,
    this.alignment = Alignment.center,
    this.starColor = JovxColors.warmAccent,
    this.countColor = JovxColors.gray,
  });

  static const _gap = 4.0;

  /// The room the line takes in a card, gap above it included.
  static double heightFor(TextScaler scaler) =>
      _gap +
      math.max(
        PartnerRatingBadge.fontSize + 3,
        scaler.scale(PartnerRatingBadge.fontSize) * PartnerRatingBadge.lineHeight,
      ).ceilToDouble();

  final double? average;
  final int count;
  final AlignmentGeometry alignment;
  final Color starColor;
  final Color countColor;

  @override
  Widget build(BuildContext context) => SizedBox(
        key: const Key('partner-rating-line'),
        height: heightFor(MediaQuery.textScalerOf(context)),
        child: Padding(
          padding: const EdgeInsets.only(top: _gap),
          child: Align(
            alignment: alignment,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: alignment,
              child: PartnerRatingBadge(average: average, count: count, starColor: starColor, countColor: countColor),
            ),
          ),
        ),
      );
}
