import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_partner_rating_strings.dart';
import '../domain/partner_ratings_repository.dart';
import 'rating_stars.dart';

/// The average, the number of ratings and how they spread over the five star values.
class PartnerRatingsSummaryHeader extends StatelessWidget {
  const PartnerRatingsSummaryHeader({super.key, required this.summary});

  final PartnerRatingSummary summary;

  @override
  Widget build(BuildContext context) {
    final average = summary.average ?? 0;
    return Container(
      key: const Key('partner-ratings-summary'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatRatingValue(average),
                key: const Key('partner-ratings-average'),
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: JovxColors.evergreen, fontSize: 34, fontWeight: FontWeight.w700),
              ),
              RatingStars(value: average, size: 16),
              const SizedBox(height: 4),
              Text(
                JovxPartnerRatingStrings.ratingsCount(summary.count),
                key: const Key('partner-ratings-count'),
                style: const TextStyle(color: JovxColors.gray, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var stars = 5; stars >= 1; stars--)
                  _DistributionBar(stars: stars, count: summary.countFor(stars), total: summary.count),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({required this.stars, required this.count, required this.total});

  final int stars;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(color: JovxColors.gray, fontSize: 12);
    return Semantics(
      label: '${JovxPartnerRatingStrings.pickStars(stars)}: ${JovxPartnerRatingStrings.ratingsCount(count)}',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              SizedBox(width: 10, child: Text('$stars', textDirection: TextDirection.ltr, style: small)),
              const Icon(Icons.star_rounded, size: 13, color: JovxColors.warmAccent),
              const SizedBox(width: 6),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(JovxRadii.pill),
                  child: LinearProgressIndicator(
                    value: total <= 0 ? 0 : (count / total).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: JovxColors.softGray,
                    color: JovxColors.warmAccent,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 28,
                child: Text(
                  '$count',
                  key: Key('partner-ratings-bar-$stars'),
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: small,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
