import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../store/presentation/product_sheet_launcher.dart';
import '../domain/home_offer.dart';
import '../../store/presentation/jovx_product_card.dart';
import 'home_discount_card.dart';
import 'home_discounts_controller.dart';
import 'home_snap_strip.dart';
import 'home_v3_widgets.dart';
import '../../../core/localization/jovx_l10n.dart';

/// "Biggest discounts" on Home: the server's list as a strip with two cards in
/// view, swiped two cards at a time so each swipe shows two new products, with
/// dots and a "view all" link.
class HomeDiscountsSection extends StatelessWidget {
  final HomeDiscountsController controller;

  /// The app's controller: what a product's sheet needs to open the partner's
  /// page and to send the member's position.
  final JovxController appController;

  /// "View all": Home opens the Store ordered by the biggest discount (owner
  /// request 2026-12-13). Without it the link is not shown.
  final VoidCallback? onSeeAll;
  const HomeDiscountsSection({
    super.key,
    required this.controller,
    required this.appController,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final offers = controller.offers;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 22),
          HomeV3SectionTitle(
            title: jovxL10n.homeTopDiscounts,
            icon: Icons.local_offer_outlined,
            trailing: offers.isEmpty || onSeeAll == null
                ? null
                : HomeSeeAllLink(
                    key: const Key('home-discounts-all'),
                    onPressed: onSeeAll,
                  ),
          ),
          const SizedBox(height: 10),
          if (controller.loading && offers.isEmpty)
            const LinearProgressIndicator(),
          if (controller.failed)
            TextButton.icon(
              onPressed: controller.load,
              icon: const Icon(Icons.refresh),
              label: Text(jovxL10n.homeOffersUpdateFailed),
            ),
          if (offers.isEmpty && controller.loaded && !controller.failed)
            Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(jovxL10n.homeNoDiscounts),
            ),
          if (offers.isNotEmpty) _strip(offers),
        ],
      );
    },
  );

  Widget _strip(List<HomeOffer> offers) => LayoutBuilder(
    builder: (context, c) {
      // The same width as the cards of the Store grid.
      final width = JovxProductCard.widthFor(
        MediaQuery.sizeOf(context).width - 32,
      ).clamp(0.0, c.maxWidth);
      return HomeSnapStrip(
        itemWidth: width,
        itemsPerSwipe: 2,
        children: [
          for (final offer in offers)
            HomeDiscountCard.offer(
              offer,
              onTap: () =>
                  showProductSheet(context, offer, controller: appController),
            ),
        ],
      );
    },
  );
}
