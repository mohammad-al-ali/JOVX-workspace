import 'package:flutter/material.dart';

import '../domain/home_offer.dart';
import 'home_discount_card.dart';
import 'home_discounts_controller.dart';
import 'home_discounts_screen.dart';
import 'home_offer_sheet.dart';
import 'home_redesign_widgets.dart';
import 'home_snap_strip.dart';
import 'home_v3_widgets.dart';

/// "Biggest discounts" on Home: the server's list as a strip swiped card by
/// card, with dots and a link to every discount.
class HomeDiscountsSection extends StatelessWidget {
  final HomeDiscountsController controller;
  const HomeDiscountsSection({super.key, required this.controller});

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
            title: 'أكبر الخصومات',
            icon: Icons.local_offer_outlined,
            trailing: offers.isEmpty
                ? null
                : TextButton(
                    key: const Key('home-discounts-all'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => HomeDiscountsScreen(
                          repository: controller.repository,
                        ),
                      ),
                    ),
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
          if (controller.loading && offers.isEmpty)
            const LinearProgressIndicator(),
          if (controller.failed)
            TextButton.icon(
              onPressed: controller.load,
              icon: const Icon(Icons.refresh),
              label: const Text('تعذر تحديث العروض · إعادة المحاولة'),
            ),
          if (offers.isEmpty && controller.loaded && !controller.failed)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('لا توجد خصومات متاحة حالياً.'),
            ),
          if (offers.isNotEmpty) _strip(offers),
        ],
      );
    },
  );

  Widget _strip(List<HomeOffer> offers) => LayoutBuilder(
    builder: (context, c) {
      // Two cards and part of a third show there is more to swipe to.
      // Larger text widens the cards.
      final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
        1.0,
        1.5,
      );
      final width = (154.0 * scale).clamp(0.0, c.maxWidth);
      return HomeSnapStrip(
        itemWidth: width,
        children: [
          for (final offer in offers)
            HomeDiscountCard.offer(
              offer,
              onTap: () => showHomeOfferSheet(context, offer),
            ),
        ],
      );
    },
  );
}
