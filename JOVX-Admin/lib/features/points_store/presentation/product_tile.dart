import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/points_store.dart';
import 'points_store_strings.dart';
import 'points_store_widgets.dart';

/// One product: picture (or a placeholder), name, price, stock, state badges
/// and the publish switch.
class ProductTile extends StatelessWidget {
  final RewardProduct product;
  final bool enabled;
  final VoidCallback onEdit;
  final ValueChanged<bool> onPublishChanged;

  const ProductTile({
    super.key,
    required this.product,
    required this.enabled,
    required this.onEdit,
    required this.onPublishChanged,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 4),
    child: InkWell(
      key: Key('reward-product-${product.id}'),
      borderRadius: BorderRadius.circular(AdminRadius.medium),
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductThumb(url: product.imageUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${PointsStoreStrings.priceOf(product.pointsPrice)} · '
                    '${PointsStoreStrings.stockOf(product.stock)}',
                    style: const TextStyle(color: AdminPalette.muted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (product.published)
                        const PointsStoreBadge(
                          PointsStoreStrings.published,
                          color: AdminPalette.success,
                        )
                      else
                        const PointsStoreBadge(
                          PointsStoreStrings.hidden,
                          color: AdminPalette.muted,
                        ),
                      if (product.soldOut)
                        const PointsStoreBadge(
                          PointsStoreStrings.soldOut,
                          color: AdminPalette.danger,
                        ),
                      if (product.shown)
                        const PointsStoreBadge(
                          PointsStoreStrings.visibleToMembers,
                          color: AdminPalette.info,
                        ),
                      if (product.imageUrl == null)
                        const PointsStoreBadge(
                          PointsStoreStrings.noImage,
                          color: AdminPalette.warning,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Switch(
              key: Key('reward-product-switch-${product.id}'),
              value: product.published,
              onChanged: enabled ? onPublishChanged : null,
            ),
          ],
        ),
      ),
    ),
  );
}

/// The product picture, or a placeholder when it has none or cannot load.
class ProductThumb extends StatelessWidget {
  final String? url;
  final double size;

  const ProductThumb({super.key, this.url, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AdminPalette.softGray,
        borderRadius: BorderRadius.circular(AdminRadius.small),
      ),
      child: const Icon(Icons.card_giftcard_rounded, color: AdminPalette.muted),
    );
    final address = url;
    if (address == null) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AdminRadius.small),
      child: Image.network(
        address,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
