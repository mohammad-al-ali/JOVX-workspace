import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_catalog_strings.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../store/presentation/jovx_product_card.dart';
import '../domain/partner_catalog_repository.dart';

/// How the product looks to a customer: the same card the member Store uses, drawn from what
/// the partner typed and the server's answer for the member price and points.
class PartnerProductPreview extends StatelessWidget {
  const PartnerProductPreview({
    super.key,
    required this.storeName,
    required this.name,
    required this.price,
    required this.quote,
    required this.quoteFailed,
    this.imageUrl,
    this.stockTracked = false,
    this.stock,
    this.published = true,
    this.approved = false,
  });

  final String storeName;
  final String name;
  final int? price;
  final PartnerProductQuote? quote;
  final bool quoteFailed;
  final String? imageUrl;
  final bool stockTracked;
  final int? stock;
  final bool published;

  /// True once the administration approved the product (editing a live product).
  final bool approved;

  /// A tracked product with no quantity is hidden from customers (owner decision 2026-12-21).
  bool get _noStock => stockTracked && (stock ?? 0) <= 0;

  String get _visibility {
    if (!published) return JovxPartnerCatalogStrings.previewHiddenUnpublished;
    if (_noStock) return JovxPartnerCatalogStrings.previewHiddenNoStock;
    return approved ? JovxPartnerCatalogStrings.previewVisible : JovxPartnerCatalogStrings.previewPending;
  }

  @override
  Widget build(BuildContext context) {
    final shown = (price ?? 0) > 0;
    final q = shown ? quote : null;
    final width = JovxProductCard.widthFor(MediaQuery.sizeOf(context).width - 32 - 28);
    final hidden = !published || _noStock;
    return Container(
      key: const Key('product-preview'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            JovxPartnerCatalogStrings.previewTitle,
            style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            JovxPartnerCatalogStrings.previewHelp,
            style: JovxTypography.caption.copyWith(color: JovxColors.gray),
          ),
          const SizedBox(height: 12),
          Center(
            child: Opacity(
              opacity: hidden ? .45 : 1,
              child: SizedBox(
                width: width,
                child: IgnorePointer(
                  child: JovxProductCard(
                    image: (context, fit, alignment) => imageUrl == null
                        ? const ColoredBox(
                            color: JovxColors.mintSoft,
                            child: Center(child: Icon(Icons.image_outlined, color: JovxColors.emerald, size: 36)),
                          )
                        : JovxCachedNetworkImage(url: imageUrl!, fit: fit),
                    seller: storeName,
                    name: name.trim().isEmpty ? JovxPartnerCatalogStrings.previewNamePlaceholder : name.trim(),
                    price: q?.memberPrice ?? price ?? 0,
                    oldPrice: q != null && (price ?? 0) > q.memberPrice ? price : null,
                    discountPercent: q?.discountPercent ?? 0,
                    points: q?.memberPoints ?? 0,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _visibility,
            key: const Key('preview-visibility'),
            textAlign: TextAlign.center,
            style: JovxTypography.caption.copyWith(color: hidden ? JovxColors.error : JovxColors.gray),
          ),
          if (shown && quote == null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                quoteFailed
                    ? JovxPartnerCatalogStrings.previewQuoteFailed
                    : JovxPartnerCatalogStrings.previewMemberPriceHint,
                textAlign: TextAlign.center,
                style: JovxTypography.caption.copyWith(color: JovxColors.gray),
              ),
            ),
        ],
      ),
    );
  }
}
