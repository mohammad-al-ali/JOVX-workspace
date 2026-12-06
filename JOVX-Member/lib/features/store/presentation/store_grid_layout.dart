import 'package:flutter/material.dart';

import 'jovx_product_card.dart';

/// Two columns of product cards, each as tall as a [JovxProductCard] at that
/// width and text size.
SliverGridDelegateWithFixedCrossAxisCount storeProductGridDelegate(
  BuildContext context,
  double availableWidth,
) {
  final cardWidth = JovxProductCard.widthFor(availableWidth);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    mainAxisExtent: JovxProductCard.heightFor(
      cardWidth,
      MediaQuery.textScalerOf(context),
    ).ceilToDouble(),
  );
}
