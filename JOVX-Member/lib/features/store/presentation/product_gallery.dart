import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_product_strings.dart';
import '../../home/presentation/home_discount_card.dart' show HomeOfferImage;

/// The product's pictures: one picture, or a pager with dots when there are
/// several. A product without pictures shows the app's placeholder. [badges]
/// sit over the picture's start corner (the discount, «غير متوفر حالياً»).
class ProductGallery extends StatefulWidget {
  static const dotsKey = Key('product-gallery-dots');

  /// Key of the dot for the picture at [index].
  static Key dotKey(int index) => Key('product-gallery-dot-$index');

  final List<String> pictures;
  final List<Widget> badges;

  const ProductGallery({
    super.key,
    required this.pictures,
    this.badges = const [],
  });

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pictures = widget.pictures;
    return ClipRRect(
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      child: AspectRatio(
        // Nothing to look at: the placeholder leaves the room to the words.
        aspectRatio: pictures.isEmpty ? 2 : 4 / 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (pictures.length < 2)
              HomeOfferImage(url: pictures.isEmpty ? '' : pictures.single)
            else
              PageView.builder(
                controller: _pages,
                itemCount: pictures.length,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) => Semantics(
                  label: JovxProductStrings.pictureOf(
                    index + 1,
                    pictures.length,
                  ),
                  child: HomeOfferImage(url: pictures[index]),
                ),
              ),
            if (widget.badges.isNotEmpty)
              PositionedDirectional(
                top: JovxSpacing.xs,
                start: JovxSpacing.xs,
                end: JovxSpacing.xs,
                child: Wrap(
                  spacing: JovxSpacing.xxs,
                  runSpacing: JovxSpacing.xxs,
                  children: widget.badges,
                ),
              ),
            if (pictures.length > 1)
              PositionedDirectional(
                bottom: JovxSpacing.xs,
                start: 0,
                end: 0,
                child: ExcludeSemantics(
                  child: Row(
                    key: ProductGallery.dotsKey,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < pictures.length; i++)
                        AnimatedContainer(
                          key: ProductGallery.dotKey(i),
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _index ? 18 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i == _index
                                ? JovxColors.white
                                : JovxColors.white.withValues(alpha: .6),
                            borderRadius: BorderRadius.circular(JovxRadii.pill),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
