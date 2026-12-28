import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/points_store.dart';
import 'points_store_strings.dart';
import 'points_store_widgets.dart';

/// One product, shaped like the card members see: the picture, the pickup
/// place, the name, the price in points, then stock and the publish switch.
class ProductCard extends StatelessWidget {
  final RewardProduct product;
  final bool enabled;
  final VoidCallback onEdit;
  final ValueChanged<bool> onPublishChanged;

  const ProductCard({
    super.key,
    required this.product,
    required this.enabled,
    required this.onEdit,
    required this.onPublishChanged,
  });

  Widget _picture() => AspectRatio(
    aspectRatio: 4 / 3,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ProductThumb(url: product.imageUrl, size: null),
        if (product.soldOut)
          Container(
            color: Colors.white.withValues(alpha: .72),
            alignment: Alignment.center,
            child: const PointsStoreBadge(
              PointsStoreStrings.soldOut,
              color: AdminPalette.danger,
            ),
          ),
        if (!product.published)
          const PositionedDirectional(
            top: 8,
            start: 8,
            child: ColoredBox(
              color: AdminPalette.surface,
              child: PointsStoreBadge(
                PointsStoreStrings.hidden,
                color: AdminPalette.muted,
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Material(
    color: AdminPalette.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AdminRadius.medium),
      side: const BorderSide(color: AdminPalette.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: Key('reward-product-${product.id}'),
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _picture(),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.pickupPlace,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AdminPalette.emerald,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  PointsStoreStrings.priceOf(product.pointsPrice),
                  style: const TextStyle(
                    color: AdminPalette.forest,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 10, end: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    PointsStoreStrings.stockOf(product.stock),
                    style: const TextStyle(
                      color: AdminPalette.muted,
                      fontSize: 12,
                    ),
                  ),
                ),
                Tooltip(
                  message: PointsStoreStrings.publishSwitch,
                  child: Transform.scale(
                    scale: .8,
                    child: Switch(
                      key: Key('reward-product-switch-${product.id}'),
                      value: product.published,
                      onChanged: enabled ? onPublishChanged : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// The product picture, or a placeholder when it has none or cannot load.
/// A null [size] fills the space it is given.
class ProductThumb extends StatelessWidget {
  final String? url;
  final double? size;

  const ProductThumb({super.key, this.url, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: AdminPalette.softGray,
      child: const Icon(Icons.card_giftcard_rounded, color: AdminPalette.muted),
    );
    final address = url;
    final picture = address == null
        ? placeholder
        : Image.network(
            address,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          );
    return size == null
        ? picture
        : ClipRRect(
            borderRadius: BorderRadius.circular(AdminRadius.small),
            child: picture,
          );
  }
}
