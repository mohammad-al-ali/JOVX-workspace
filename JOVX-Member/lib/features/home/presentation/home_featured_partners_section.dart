import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../partner_ratings/presentation/partner_rating_badge.dart';
import '../../partners/domain/featured_partners.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/presentation/partner_card_parts.dart';
import 'home_featured_partners_controller.dart';
import 'home_redesign_widgets.dart';
import 'home_snap_strip.dart';
import 'home_v3_widgets.dart';

/// "Featured partners" on Home: gold, then silver, then bronze partners in the
/// server's order, as a strip swiped card by card. Hidden while there are none.
class HomeFeaturedPartnersSection extends StatelessWidget {
  final HomeFeaturedPartnersController controller;

  /// The legacy catalog partners: they still hold the pictures and the
  /// partner page.
  final List<PartnerSummary> catalogPartners;

  /// Called with the partner to open and its Spring partner id, when the
  /// server sent one.
  final void Function(PartnerSummary partner, String? springPartnerId)
  onPartnerTap;
  final VoidCallback onSeeAll;

  const HomeFeaturedPartnersSection({
    super.key,
    required this.controller,
    required this.catalogPartners,
    required this.onPartnerTap,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final featured = controller.partners;
      if (featured.isEmpty) return const SizedBox.shrink();
      return Column(
        key: const Key('home-featured-partners'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 22),
          HomeV3SectionTitle(
            title: 'شركاء مميزون',
            icon: Icons.workspace_premium_outlined,
            trailing: TextButton(
              key: const Key('home-featured-all'),
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                foregroundColor: homeCardForest,
                visualDensity: VisualDensity.compact,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('عرض الكل'),
                  Icon(Icons.chevron_left, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) {
              // Same width as the discount cards above: two and part of a
              // third show there is more to swipe to.
              final scale = (MediaQuery.textScalerOf(context).scale(14) / 14)
                  .clamp(1.0, 1.5);
              return HomeSnapStrip(
                scrollKey: const Key('home-featured-strip'),
                itemWidth: (154.0 * scale).clamp(0.0, c.maxWidth),
                children: [
                  for (final item in featured)
                    _card(
                      item,
                      directoryEntries([item.store], catalogPartners).single,
                    ),
                ],
              );
            },
          ),
        ],
      );
    },
  );

  Widget _card(FeaturedPartner item, DirectoryEntry entry) =>
      _FeaturedPartnerCard(
        key: ValueKey('home-featured-${item.store.id}'),
        partner: entry.partner,
        tier: item.store.tier,
        discountPercent: item.store.discountPercent,
        category: item.store.category,
        storeCount: item.storeCount,
        ratingAverage: item.store.ratingAverage,
        ratingCount: item.store.ratingCount,
        onTap: () => onPartnerTap(entry.partner, item.store.partnerId),
      );
}

class _FeaturedPartnerCard extends StatelessWidget {
  final PartnerSummary partner;
  final PartnerTier? tier;
  final double discountPercent;
  final String category;
  final int storeCount;
  final double? ratingAverage;
  final int ratingCount;
  final VoidCallback onTap;

  const _FeaturedPartnerCard({
    super.key,
    required this.partner,
    required this.tier,
    required this.discountPercent,
    required this.category,
    required this.storeCount,
    required this.ratingAverage,
    required this.ratingCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (category.trim().isNotEmpty) category.trim(),
      _stores(storeCount),
    ].join(' · ');
    return Material(
      color: JovxColors.white,
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: JovxColors.lightGray),
            borderRadius: BorderRadius.circular(JovxRadii.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 1.65,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PartnerCoverImage(partner: partner),
                    if (tier != null)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: PartnerTierBadge(tier: tier!),
                      ),
                    // One row, so the rating and the discount cannot cover
                    // each other on a narrow card: the rating shrinks instead.
                    PositionedDirectional(
                      bottom: 8,
                      start: 8,
                      end: 8,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: PartnerRatingBadge(
                                average: ratingAverage,
                                count: ratingCount,
                                compact: true,
                                onImage: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (discountPercent > 0)
                            Container(
                              key: const Key('home-featured-discount'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: homeCardForest,
                                borderRadius: BorderRadius.circular(
                                  JovxRadii.pill,
                                ),
                              ),
                              child: Text(
                                '${_percent(discountPercent)}%',
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Color(0xFFFFF9EE),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: JovxColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: JovxColors.gray,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _percent(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  static String _stores(int count) => switch (count) {
    <= 1 => 'فرع واحد',
    2 => 'فرعان',
    <= 10 => '$count فروع',
    _ => '$count فرعاً',
  };
}
