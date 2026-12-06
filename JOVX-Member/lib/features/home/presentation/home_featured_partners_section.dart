import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../partners/domain/featured_partners.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/presentation/jovx_partner_card.dart';
import '../../partners/presentation/partner_favorite.dart';
import 'home_featured_partners_controller.dart';
import 'home_redesign_widgets.dart';
import 'home_snap_strip.dart';
import 'home_v3_widgets.dart';

/// "Featured partners" on Home: the partners the server picks (up to three
/// gold partners, taking turns each day), in its order, as a strip swiped card
/// by card, each in its tier frame. Hidden while there are none.
class HomeFeaturedPartnersSection extends StatelessWidget {
  final HomeFeaturedPartnersController controller;

  /// The legacy catalog partners: they still hold the pictures and the
  /// partner page.
  final List<PartnerSummary> catalogPartners;

  /// Called with the partner to open, its Spring partner id when the server
  /// sent one, and its tier.
  final void Function(
    PartnerSummary partner,
    String? springPartnerId,
    PartnerTier? tier,
  )
  onPartnerTap;
  final VoidCallback onSeeAll;

  /// The signed-in member's favourites; null hides the hearts.
  final JovxController? app;

  const HomeFeaturedPartnersSection({
    super.key,
    required this.controller,
    this.app,
    required this.catalogPartners,
    required this.onPartnerTap,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([controller, ?app]),
    builder: (context, _) {
      final featured = controller.partners;
      if (featured.isEmpty) return const SizedBox.shrink();
      // The cards of the strip keep one height: once any partner is rated,
      // every card has the rating line, empty for the unrated ones.
      final ratingLine = featured.any((item) => item.store.ratingCount > 0);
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
              // The same width as the cards of the Partners grid.
              final width = JovxPartnerCard.widthFor(
                MediaQuery.sizeOf(context).width,
              );
              return HomeSnapStrip(
                scrollKey: const Key('home-featured-strip'),
                itemWidth: width.clamp(0.0, c.maxWidth),
                children: [
                  for (final item in featured)
                    _card(
                      context,
                      item,
                      directoryEntries([item.store], catalogPartners).single,
                      ratingLine,
                    ),
                ],
              );
            },
          ),
        ],
      );
    },
  );

  Widget _card(
    BuildContext context,
    FeaturedPartner item,
    DirectoryEntry entry,
    bool ratingLine,
  ) {
    final app = this.app;
    final partner = entry.partner;
    return JovxPartnerCard(
      key: ValueKey('home-featured-${item.store.id}'),
      partner: partner,
      tier: item.store.tier,
      discountPercent: item.store.discountPercent,
      subtitle: JovxPartnerCard.subtitleFor(partner.category, entry.distanceKm),
      ratingAverage: item.store.ratingAverage,
      ratingCount: item.store.ratingCount,
      ratingLine: ratingLine,
      favorite: app == null ? null : partnerIsFavorite(app, partner.id),
      onFavoriteTap: app == null
          ? null
          : partnerFavoriteAction(context, app, partner.id),
      onTap: () => onPartnerTap(partner, item.store.partnerId, item.store.tier),
    );
  }
}
