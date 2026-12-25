import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_typography.dart';
import '../../home/domain/home_offer.dart';
import 'product_benefit_line.dart';
import 'store_widgets.dart' show storeMoney;

/// What the product is and what it costs, the same on its sheet and on its
/// page: its name, its store and category, the member's price beside the old
/// one, and what the member gains.
class ProductHeadline extends StatelessWidget {
  final HomeOffer offer;

  const ProductHeadline({super.key, required this.offer});

  @override
  Widget build(BuildContext context) {
    final from = [
      offer.storeName,
      offer.categoryName,
    ].where((part) => part.isNotEmpty).join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          offer.name,
          style: JovxTypography.sectionTitle.copyWith(
            color: JovxColors.brandForest,
          ),
        ),
        if (from.isNotEmpty) ...[
          const SizedBox(height: JovxSpacing.xxs),
          Text(
            from,
            style: JovxTypography.label.copyWith(color: JovxColors.gray),
          ),
        ],
        const SizedBox(height: JovxSpacing.sm),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: JovxSpacing.sm,
          children: [
            Text(
              storeMoney(offer.memberPrice),
              style: JovxTypography.metric.copyWith(
                color: JovxColors.brandForest,
                fontSize: 26,
              ),
            ),
            if (offer.price > offer.memberPrice)
              Text(
                storeMoney(offer.price),
                style: JovxTypography.body.copyWith(
                  color: JovxColors.gray,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
          ],
        ),
        if (productBenefitLine(offer) case final benefit?) ...[
          const SizedBox(height: JovxSpacing.sm),
          _Benefit(benefit),
        ],
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  final String text;
  const _Benefit(this.text);

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('product-benefit'),
    padding: const EdgeInsets.symmetric(
      horizontal: JovxSpacing.sm,
      vertical: JovxSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: JovxColors.warmSoft,
      borderRadius: BorderRadius.circular(JovxRadii.sm),
    ),
    child: Row(
      children: [
        const Icon(Icons.stars_rounded, size: 20, color: JovxColors.warning),
        const SizedBox(width: JovxSpacing.xs),
        Expanded(
          child: Text(
            text,
            style: JovxTypography.label.copyWith(
              color: JovxColors.onBrandGold,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
