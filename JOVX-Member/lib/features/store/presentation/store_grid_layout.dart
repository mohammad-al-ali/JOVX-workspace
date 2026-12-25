import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../home/domain/home_offer.dart';
import 'jovx_product_card.dart';

const _gap = 12.0;

/// The product cards of the Store and of a partner's page, two in a row.
///
/// A row is as tall as its longer name needs, so a row of short names keeps no
/// empty line under its cards.
class StoreProductGrid extends StatelessWidget {
  final List<HomeOffer> products;
  final Widget Function(HomeOffer product) cardBuilder;

  const StoreProductGrid({
    super.key,
    required this.products,
    required this.cardBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final rows = (products.length + 1) ~/ 2;
    return SliverList.builder(
      itemCount: rows,
      itemBuilder: (context, row) => Padding(
        padding: EdgeInsets.only(bottom: row == rows - 1 ? 0 : _gap),
        child: LayoutBuilder(
          builder: (context, constraints) => _row(
            context,
            products.skip(row * 2).take(2).toList(),
            JovxProductCard.widthFor(constraints.maxWidth),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, List<HomeOffer> pair, double cardWidth) {
    final nameLines = pair
        .map((p) => JovxProductCard.nameLines(context, p.name, cardWidth))
        .reduce(math.max);
    final height = JovxProductCard.heightFor(
      cardWidth,
      MediaQuery.textScalerOf(context),
      nameLines: nameLines,
    ).ceilToDouble();
    return Row(
      children: [
        for (final (index, product) in pair.indexed) ...[
          if (index > 0) const SizedBox(width: _gap),
          SizedBox(
            width: cardWidth,
            height: height,
            child: cardBuilder(product),
          ),
        ],
      ],
    );
  }
}

/// The grid of the loading placeholders: the same two columns, each card as
/// tall as one with a short name.
SliverGridDelegateWithFixedCrossAxisCount storeProductGridDelegate(
  BuildContext context,
  double availableWidth,
) {
  final cardWidth = JovxProductCard.widthFor(availableWidth);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: _gap,
    crossAxisSpacing: _gap,
    mainAxisExtent: JovxProductCard.heightFor(
      cardWidth,
      MediaQuery.textScalerOf(context),
      nameLines: 1,
    ).ceilToDouble(),
  );
}
