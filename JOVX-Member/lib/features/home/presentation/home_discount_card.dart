import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../store/presentation/store_widgets.dart' show storeMoney;
import '../domain/home_offer.dart';
import 'home_redesign_widgets.dart';

/// One discounted product: image with the discount badge (and the featured
/// badge for featured partners), then seller, name, both prices and points.
class HomeDiscountCard extends StatelessWidget {
  static const imageHeight = 112.0;

  final String seller, name;
  final int price, memberPrice, discountPercent, points;
  final bool featured;
  final Widget image;
  final VoidCallback? onTap;

  const HomeDiscountCard({
    super.key,
    required this.seller,
    required this.name,
    required this.price,
    required this.memberPrice,
    required this.discountPercent,
    required this.points,
    required this.image,
    this.featured = false,
    this.onTap,
  });

  /// The card for an [offer] from the server.
  HomeDiscountCard.offer(HomeOffer offer, {this.onTap})
    : seller = offer.storeName,
      name = offer.name,
      price = offer.price,
      memberPrice = offer.memberPrice,
      discountPercent = offer.discountPercent,
      points = offer.points,
      featured = offer.featured,
      image = HomeOfferImage(url: offer.imageUrl),
      super(key: ValueKey('home-discount-${offer.id}'));

  @override
  Widget build(BuildContext context) => Material(
    color: homeCardCream,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Color(0xFFEFE3C8)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: imageHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                image,
                PositionedDirectional(
                  top: 8,
                  start: 8,
                  child: _Badge(
                    color: homeCardGold,
                    child: Text(
                      '$discountPercent%',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: homeCardForest,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                if (featured)
                  const PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: _Badge(
                      color: homeCardForest,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: homeCardGold,
                          ),
                          SizedBox(width: 3),
                          Text(
                            'مميز',
                            style: TextStyle(
                              color: homeCardGold,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  seller,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: JovxColors.gray, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: homeCardForest,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                _money(
                  memberPrice,
                  const TextStyle(
                    color: homeCardForest,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                _money(
                  price,
                  const TextStyle(
                    color: JovxColors.gray,
                    decoration: TextDecoration.lineThrough,
                    fontSize: 12,
                  ),
                ),
                if (points > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEFC2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.stars_rounded,
                          size: 13,
                          color: Color(0xFFA56F34),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${JovxCurrency.formatNumber(points)} نقطة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: homeCardForest,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );

  /// Large amounts shrink to the card instead of being cut off.
  Widget _money(int value, TextStyle style) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(storeMoney(value), style: style),
  );
}

class _Badge extends StatelessWidget {
  final Color color;
  final Widget child;
  const _Badge({required this.color, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );
}

/// The offer's picture, or a plain placeholder when it has none.
class HomeOfferImage extends StatelessWidget {
  final String url;
  const HomeOfferImage({super.key, required this.url});

  static Widget _placeholder() => const ColoredBox(
    color: Color(0xFFF4E9D4),
    child: Center(
      child: Icon(Icons.local_offer_outlined, size: 28, color: homeCardForest),
    ),
  );

  @override
  Widget build(BuildContext context) => url.isEmpty
      ? _placeholder()
      : JovxCachedNetworkImage(
          url: url,
          cacheWidth: 480,
          optimizeSupabase: false,
          placeholderBuilder: _placeholder,
          errorBuilder: _placeholder,
        );
}
