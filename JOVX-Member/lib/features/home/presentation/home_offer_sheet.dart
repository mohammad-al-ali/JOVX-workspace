import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../store/presentation/store_widgets.dart' show storeMoney;
import '../domain/home_offer.dart';
import 'home_discount_card.dart';
import 'home_redesign_widgets.dart';

/// The offer's details over the current page.
Future<void> showHomeOfferSheet(BuildContext context, HomeOffer offer) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: homeCardCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: HomeOfferSheet(offer: offer),
      ),
    );

class HomeOfferSheet extends StatelessWidget {
  final HomeOffer offer;
  const HomeOfferSheet({super.key, required this.offer});

  @override
  Widget build(BuildContext context) {
    final from = [
      offer.storeName,
      offer.categoryName,
    ].where((part) => part.isNotEmpty).join(' · ');
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD9CFB6),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  HomeOfferImage(url: offer.imageUrl),
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: homeCardGold,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${offer.discountPercent}%',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: homeCardForest,
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (from.isNotEmpty)
            Text(
              from,
              style: const TextStyle(color: JovxColors.gray, fontSize: 13),
            ),
          const SizedBox(height: 2),
          Text(
            offer.name,
            style: const TextStyle(
              color: homeCardForest,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
          if (offer.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(offer.description, style: const TextStyle(height: 1.5)),
          ],
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            children: [
              Text(
                storeMoney(offer.memberPrice),
                style: const TextStyle(
                  color: homeCardForest,
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                ),
              ),
              Text(
                storeMoney(offer.price),
                style: const TextStyle(
                  color: JovxColors.gray,
                  decoration: TextDecoration.lineThrough,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [
              'توفّر ${storeMoney(offer.saving)}',
              if (offer.points > 0)
                'وتكسب ${JovxCurrency.formatNumber(offer.points)} نقطة',
            ].join(' '),
            style: const TextStyle(color: homeCardForest, fontSize: 14),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: homeCardForest,
              side: const BorderSide(color: homeCardForest),
              shape: const StadiumBorder(),
              minimumSize: const Size.fromHeight(46),
            ),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }
}
