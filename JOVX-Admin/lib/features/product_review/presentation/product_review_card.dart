import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/product_review.dart';
import 'product_review_strings.dart';

/// Everything the server says about one product, with the three decisions under it.
class ProductReviewCard extends StatelessWidget {
  const ProductReviewCard({
    super.key,
    required this.product,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onHide,
  });

  final ReviewProduct product;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onHide;

  /// The server accepts or refuses only a waiting product and hides only an
  /// accepted one; a status this build does not know keeps every action.
  bool _offers(ProductReviewStatus from) =>
      product.status == null || product.status == from;

  String _money(int amount) => ProductReviewStrings.money(number(amount), product.currency);

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AdminSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  product.name.isEmpty ? ProductReviewStrings.unnamed : product.name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: AdminSpace.xs),
              AdminStatusChip(
                product.status?.name ?? '',
                label: ProductReviewStrings.status(product.status),
              ),
            ],
          ),
          if (product.storeName.isNotEmpty) Text(ProductReviewStrings.store(product.storeName)),
          if (product.categoryName.isNotEmpty) Text(ProductReviewStrings.category(product.categoryName)),
          const SizedBox(height: AdminSpace.xs),
          _Pictures(urls: product.imageUrls),
          const SizedBox(height: AdminSpace.xs),
          Text(ProductReviewStrings.price(_money(product.priceAmount))),
          Text(
            ProductReviewStrings.memberPrice(
              _money(product.memberPriceAmount),
              custom: product.customMemberPrice,
            ),
          ),
          Text(ProductReviewStrings.points(number(product.points))),
          if (product.memberPoints != product.points)
            Text(ProductReviewStrings.memberPoints(number(product.memberPoints))),
          Text(
            product.stockTracked
                ? ProductReviewStrings.stock(number(product.stock ?? 0))
                : ProductReviewStrings.untrackedStock,
          ),
          Text(product.visibleToMembers ? ProductReviewStrings.visible : ProductReviewStrings.notVisible),
          if (!product.published) const Text(ProductReviewStrings.unpublished),
          if (product.description.isNotEmpty) ...[
            const SizedBox(height: AdminSpace.xs),
            Text(product.description),
          ],
          if (product.reviewReason.isNotEmpty) ...[
            const SizedBox(height: AdminSpace.xs),
            Container(
              padding: const EdgeInsets.all(AdminSpace.xs),
              decoration: BoxDecoration(
                color: AdminPalette.dangerSoft,
                borderRadius: BorderRadius.circular(AdminRadius.small),
              ),
              child: Text(ProductReviewStrings.reason(product.reviewReason)),
            ),
          ],
          if (product.updatedAt != null)
            Text(
              ProductReviewStrings.updatedAt(dateTimeText(product.updatedAt)),
              style: const TextStyle(color: AdminPalette.muted, fontSize: 12),
            ),
          const SizedBox(height: AdminSpace.xs),
          if (busy) const LinearProgressIndicator(),
          // Which decision is allowed is the server's to say; only the one the product
          // already carries is left out.
          Wrap(
            spacing: AdminSpace.xs,
            children: [
              if (_offers(ProductReviewStatus.pending))
                FilledButton.icon(
                  key: ValueKey('product-approve-${product.id}'),
                  onPressed: busy ? null : onApprove,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text(ProductReviewStrings.approve),
                ),
              if (_offers(ProductReviewStatus.pending))
                OutlinedButton.icon(
                  key: ValueKey('product-reject-${product.id}'),
                  onPressed: busy ? null : onReject,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text(ProductReviewStrings.reject),
                ),
              if (_offers(ProductReviewStatus.approved))
                OutlinedButton.icon(
                  key: ValueKey('product-hide-${product.id}'),
                  onPressed: busy ? null : onHide,
                  icon: const Icon(Icons.visibility_off_outlined),
                  label: const Text(ProductReviewStrings.hide),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Pictures extends StatelessWidget {
  const _Pictures({required this.urls});

  static const _size = 110.0;

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) {
      return const Text(ProductReviewStrings.noImage, style: TextStyle(color: AdminPalette.muted));
    }
    return SizedBox(
      height: _size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, _) => const SizedBox(width: AdminSpace.xs),
        itemBuilder: (_, index) => ClipRRect(
          borderRadius: BorderRadius.circular(AdminRadius.small),
          child: ColoredBox(
            color: AdminPalette.softGray,
            child: Image.network(
              urls[index],
              width: _size,
              height: _size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(
                width: _size,
                child: Center(
                  child: Text(ProductReviewStrings.imageFailed, style: TextStyle(fontSize: 12)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
