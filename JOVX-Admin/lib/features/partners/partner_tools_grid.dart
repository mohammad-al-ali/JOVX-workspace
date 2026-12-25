import 'package:flutter/material.dart';

import '../../core/access/admin_feature_visibility.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_tile_grid.dart';
import '../partner_logo_review/presentation/logo_review_screen.dart';
import '../partner_ratings/presentation/partner_ratings_moderation_screen.dart';
import '../partner_ratings/presentation/partner_ratings_strings.dart';
import '../partner_ratings/presentation/rating_reasons_screen.dart';
import '../product_review/presentation/product_review_screen.dart';
import 'frozen_points_screen.dart';
import 'partner_gifts_screen.dart';
import 'partner_topup_requests_screen.dart';
import 'partners_screen_strings.dart';

/// The doors from the partners page to its reviews and requests.
class PartnerToolsGrid extends StatelessWidget {
  const PartnerToolsGrid({
    super.key,
    required this.repository,
    required this.canReviewProducts,
  });

  final AdminRepository repository;
  final bool canReviewProducts;

  @override
  Widget build(BuildContext context) {
    const ratings = PartnerRatingsStrings();
    VoidCallback open(Widget Function() page) =>
        () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => page()),
        );
    return AdminTileGrid(
      tiles: [
        if (canReviewProducts)
          AdminTile(
            key: const Key('open-product-review'),
            icon: Icons.rate_review_outlined,
            label: PartnersScreenStrings.products,
            onTap: open(() => const ProductReviewScreen()),
          ),
        AdminTile(
          key: const Key('open-logo-review'),
          icon: Icons.image_search_outlined,
          label: PartnersScreenStrings.logos,
          onTap: open(() => const LogoReviewScreen()),
        ),
        AdminTile(
          icon: Icons.star_outline_rounded,
          label: ratings.entryRatings,
          onTap: open(() => const PartnerRatingsModerationScreen()),
        ),
        AdminTile(
          icon: Icons.list_alt_outlined,
          label: ratings.entryReasons,
          onTap: open(() => const RatingReasonsScreen()),
        ),
        AdminTile(
          icon: Icons.account_balance_wallet_outlined,
          label: PartnersScreenStrings.topups,
          onTap: open(() => PartnerTopupRequestsScreen(repository: repository)),
        ),
        AdminTile(
          icon: Icons.assignment_return_outlined,
          label: PartnersScreenStrings.returns,
          onTap: open(
            () => PartnerTopupRequestsScreen(
              repository: repository,
              returnsMode: true,
            ),
          ),
        ),
        AdminTile(
          icon: Icons.lock_clock_outlined,
          label: PartnersScreenStrings.frozen,
          onTap: open(() => FrozenPointsScreen(repository: repository)),
        ),
        if (AdminFeatureVisibility.partnerGifts)
          AdminTile(
            icon: Icons.card_giftcard,
            label: PartnersScreenStrings.gifts,
            onTap: open(() => PartnerGiftsScreen(repository: repository)),
          ),
      ],
    );
  }
}
