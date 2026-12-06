import 'package:flutter/material.dart';

import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../store/presentation/jovx_product_card.dart';
import '../domain/home_offer.dart';
import 'home_redesign_widgets.dart';

/// One discounted product from the server's Home offers, in the shared
/// [JovxProductCard]: discount and featured badges on the picture, then
/// seller, name, member price with the old price struck out, and points.
class HomeDiscountCard extends StatelessWidget {
  final HomeOffer offer;
  final VoidCallback? onTap;

  HomeDiscountCard.offer(this.offer, {this.onTap})
    : super(key: ValueKey('home-discount-${offer.id}'));

  @override
  Widget build(BuildContext context) => JovxProductCard(
    image: (context, fit, alignment) => HomeOfferImage(url: offer.imageUrl),
    seller: offer.storeName,
    name: offer.name,
    price: offer.memberPrice,
    oldPrice: offer.price,
    discountPercent: offer.discountPercent,
    points: offer.points,
    featured: offer.featured,
    onTap: onTap,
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
