import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_partner_rating_strings.dart';
import 'rating_stars.dart';

/// "★ 4.3 (27)" for a partner card. Draws nothing while the partner has no ratings.
class PartnerRatingBadge extends StatelessWidget {
  const PartnerRatingBadge({
    super.key,
    required this.average,
    required this.count,
    this.compact = false,
    this.onImage = false,
  });

  final double? average;
  final int count;

  /// Smaller text, and no count, for tight cards.
  final bool compact;

  /// On a white pill, to stay readable over a partner's picture.
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final value = average;
    if (count <= 0 || value == null) return const SizedBox.shrink();
    final text = formatRatingValue(value);
    final size = compact ? 11.0 : 12.0;
    final badge = Semantics(
      label: JovxPartnerRatingStrings.badgeLabel(text, count),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, size: size + 3, color: JovxColors.warmAccent),
            const SizedBox(width: 2),
            Text(
              text,
              textDirection: TextDirection.ltr,
              style: TextStyle(color: JovxColors.ink, fontSize: size, fontWeight: FontWeight.w700),
            ),
            if (!compact) ...[
              const SizedBox(width: 3),
              Text(
                '($count)',
                textDirection: TextDirection.ltr,
                style: TextStyle(color: JovxColors.gray, fontSize: size),
              ),
            ],
          ],
        ),
      ),
    );
    if (!onImage) return badge;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: JovxColors.white.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: badge,
    );
  }
}
