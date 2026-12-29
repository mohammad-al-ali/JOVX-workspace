import 'package:flutter/material.dart';

import '../../core/access/admin_feature_visibility.dart';
import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../partner_logo_review/presentation/logo_review_screen.dart';
import '../partner_ratings/presentation/partner_ratings_moderation_screen.dart';
import '../partner_ratings/presentation/partner_ratings_strings.dart';
import '../partner_ratings/presentation/rating_reasons_screen.dart';
import '../partner_tiers/presentation/partner_tiers_screen.dart';
import '../partner_wallets/domain/partner_wallets.dart';
import '../partner_wallets/presentation/wallet_list_screen.dart';
import '../partner_wallets/presentation/wallet_requests_screen.dart';
import '../points_report/presentation/points_report_screen.dart';
import '../product_review/presentation/product_review_screen.dart';
import '../store_categories/presentation/store_categories_screen.dart';
import '../store_categories/presentation/store_categories_strings.dart';
import 'partner_gifts_screen.dart';
import 'partners_screen_strings.dart';

/// One destination inside a group of partner tools.
class _Tool {
  const _Tool({
    this.key,
    required this.icon,
    required this.label,
    required this.detail,
    required this.page,
  });

  final Key? key;
  final IconData icon;
  final String label;
  final String detail;
  final Widget Function() page;
}

/// Every other door of the partners page, in one sheet behind the button beside
/// the search box, so the page itself is only the list.
void showPartnerTools(
  BuildContext context, {
  required AdminRepository repository,
  required bool canReviewProducts,
  required VoidCallback onAdd,
}) {
  const ratings = PartnerRatingsStrings();
  final groups = <String, List<_Tool>>{
    PartnersScreenStrings.groupReviews: [
      if (canReviewProducts)
        _Tool(
          key: const Key('open-product-review'),
          icon: Icons.rate_review_outlined,
          label: PartnersScreenStrings.products,
          detail: PartnersScreenStrings.productsDetail,
          page: () => const ProductReviewScreen(),
        ),
      _Tool(
        key: const Key('open-logo-review'),
        icon: Icons.image_search_outlined,
        label: PartnersScreenStrings.logos,
        detail: PartnersScreenStrings.logosDetail,
        page: () => const LogoReviewScreen(),
      ),
    ],
    PartnersScreenStrings.groupWallets: [
      _Tool(
        key: const Key('open-wallet-topups'),
        icon: Icons.account_balance_wallet_outlined,
        label: PartnersScreenStrings.topups,
        detail: PartnersScreenStrings.topupsDetail,
        page: () => const WalletRequestsScreen(kind: WalletRequestKind.topup),
      ),
      _Tool(
        key: const Key('open-wallet-refunds'),
        icon: Icons.assignment_return_outlined,
        label: PartnersScreenStrings.returns,
        detail: PartnersScreenStrings.returnsDetail,
        page: () => const WalletRequestsScreen(kind: WalletRequestKind.refund),
      ),
      _Tool(
        key: const Key('open-wallet-list'),
        icon: Icons.savings_outlined,
        label: PartnersScreenStrings.frozen,
        detail: PartnersScreenStrings.frozenDetail,
        page: () => const WalletListScreen(),
      ),
      _Tool(
        key: const Key('open-points-report'),
        icon: Icons.stacked_bar_chart_outlined,
        label: PartnersScreenStrings.pointsReport,
        detail: PartnersScreenStrings.pointsReportDetail,
        page: () => const PointsReportScreen(),
      ),
      if (AdminFeatureVisibility.partnerGifts)
        _Tool(
          icon: Icons.card_giftcard,
          label: PartnersScreenStrings.gifts,
          detail: PartnersScreenStrings.giftsDetail,
          page: () => PartnerGiftsScreen(repository: repository),
        ),
    ],
    PartnersScreenStrings.groupRatings: [
      _Tool(
        key: const Key('open-partner-ratings'),
        icon: Icons.star_outline_rounded,
        label: ratings.entryRatings,
        detail: PartnersScreenStrings.ratingsDetail,
        page: () => const PartnerRatingsModerationScreen(),
      ),
      _Tool(
        key: const Key('open-rating-reasons'),
        icon: Icons.list_alt_outlined,
        label: ratings.entryReasons,
        detail: PartnersScreenStrings.reasonsDetail,
        page: () => const RatingReasonsScreen(),
      ),
    ],
    PartnersScreenStrings.groupSettings: [
      _Tool(
        key: const Key('open-partner-tiers'),
        icon: Icons.workspace_premium_outlined,
        label: PartnersScreenStrings.tiers,
        detail: PartnersScreenStrings.tiersDetail,
        page: () => const _Page(
          title: PartnersScreenStrings.tiers,
          child: PartnerTiersScreen(),
        ),
      ),
      _Tool(
        key: const Key('open-store-categories'),
        icon: Icons.category_outlined,
        label: StoreCategoriesStrings.tab,
        detail: PartnersScreenStrings.categoriesDetail,
        page: () => const _Page(
          title: StoreCategoriesStrings.title,
          child: StoreCategoriesScreen(),
        ),
      ),
    ],
  };
  final navigator = Navigator.of(context);
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheet) => SingleChildScrollView(
      key: const Key('partner-tools'),
      padding: const EdgeInsets.only(bottom: AdminSpace.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AdminSpace.md),
            child: FilledButton.icon(
              key: const Key('partner-add'),
              onPressed: () {
                Navigator.pop(sheet);
                onAdd();
              },
              icon: const Icon(Icons.add_business),
              label: const Text(PartnersScreenStrings.add),
            ),
          ),
          for (final MapEntry(key: title, value: tools) in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AdminSpace.md,
                AdminSpace.md,
                AdminSpace.md,
                AdminSpace.xxs,
              ),
              child: Text(title, style: Theme.of(sheet).textTheme.titleSmall),
            ),
            for (final tool in tools)
              ListTile(
                key: tool.key,
                leading: Icon(tool.icon, color: AdminPalette.forest),
                title: Text(tool.label),
                subtitle: Text(tool.detail),
                onTap: () {
                  Navigator.pop(sheet);
                  navigator.push(
                    MaterialPageRoute<void>(builder: (_) => tool.page()),
                  );
                },
              ),
          ],
        ],
      ),
    ),
  );
}

/// A title bar for a screen that was built to sit inside a tab.
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(title)), body: child);
}
