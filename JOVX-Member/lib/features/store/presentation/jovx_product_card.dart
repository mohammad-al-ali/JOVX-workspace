import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_motion.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_card_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_media_frame.dart';
import 'store_widgets.dart' show storeMoney;

/// The one product card of the app, on Home and in the Store: the picture
/// with the discount, the favourite heart and the featured mark, then the
/// seller, the name on two lines, the price with the old price struck out,
/// and the points.
///
/// Its height depends only on its width, the text size and the lines of its
/// name ([nameLines]), so a grid can size a row of cards with [heightFor].
class JovxProductCard extends StatelessWidget {
  static const _sellerSize = 11.0;
  static const _nameSize = 13.5;
  static const _priceSize = 16.0;
  static const _pointsSize = 11.0;
  static const _lineHeight = 1.3;

  /// Builds the picture to fill the frame.
  final JovxMediaBuilder image;
  final String seller;
  final String name;

  /// What the member pays, and the price before the discount when it is
  /// higher (struck out).
  final int price;
  final int? oldPrice;
  final int discountPercent;
  final int points;
  final bool featured;
  final bool outOfStock;

  /// How many times the product was seen; null hides the count.
  final int? views;

  /// Whether the product is a favourite; null hides the heart.
  final bool? favorite;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onTap;

  /// Says the price in words of its own (the points store prices in points).
  final String? priceText;

  /// Takes the place of the points chip, [footerHeight] tall.
  final Widget? footer;
  final double? footerHeight;

  const JovxProductCard({
    super.key,
    required this.image,
    required this.seller,
    required this.name,
    required this.price,
    this.oldPrice,
    this.discountPercent = 0,
    this.points = 0,
    this.featured = false,
    this.outOfStock = false,
    this.views,
    this.favorite,
    this.onFavoriteTap,
    this.onTap,
    this.priceText,
    this.footer,
    this.footerHeight,
  });

  /// The width of every product card in a page [contentWidth] wide (inside
  /// its margins): two columns 12 apart. Home's strip and the Store grid both
  /// use it, so the cards match.
  static double widthFor(double contentWidth) => (contentWidth - 12) / 2;

  /// How many lines [name] takes on a card [width] wide: one or two.
  static int nameLines(BuildContext context, String name, double width) {
    final painter = TextPainter(
      text: TextSpan(
        text: name,
        style: Theme.of(context).textTheme.bodyMedium
            ?.merge(_nameStyle)
            .copyWith(fontSize: _nameSize, height: _lineHeight),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      // The side padding, and a little to spare for rounding.
    )..layout(maxWidth: width - 22);
    final lines = painter.didExceedMaxLines ? 2 : 1;
    painter.dispose();
    return lines;
  }

  /// The card's height at [width]: picture plus text.
  static double heightFor(
    double width,
    TextScaler scaler, {
    int nameLines = 2,
    double? footerHeight,
  }) =>
      width / JovxMediaPolicy.productGrid.aspectRatio +
      8 +
      _line(scaler, _sellerSize) +
      2 +
      _line(scaler, _nameSize) * nameLines +
      4 +
      _line(scaler, _priceSize) +
      5 +
      (footerHeight ?? _pointsHeight(scaler)) +
      10 +
      2; // Border.

  static double _line(TextScaler scaler, double size) =>
      (scaler.scale(size) * _lineHeight).ceilToDouble();

  static double _pointsHeight(TextScaler scaler) =>
      _line(scaler, _pointsSize) + 6;

  bool get _hasOldPrice => oldPrice != null && oldPrice! > price;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final card = Material(
      color: JovxColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        side: const BorderSide(color: Color(0xFFD5DED5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            JovxMediaFrame(
              policy: JovxMediaPolicy.productGrid,
              borderRadius: BorderRadius.zero,
              builder: (context, fit, alignment) => Stack(
                fit: StackFit.expand,
                children: [
                  image(context, fit, alignment),
                  if (discountPercent > 0)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: _Badge(
                        color: _gold,
                        child: Text(
                          '$discountPercent%',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: _forest,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  if (featured)
                    const PositionedDirectional(
                      bottom: 8,
                      start: 8,
                      child: _Badge(
                        color: _forest,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star_rounded, size: 13, color: _gold),
                            SizedBox(width: 3),
                            Text(
                              JovxCardStrings.featured,
                              style: TextStyle(
                                color: _gold,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (outOfStock)
                    Positioned.fill(
                      child: Container(
                        color: Colors.white.withValues(alpha: .72),
                        alignment: Alignment.center,
                        child: const _Badge(
                          color: JovxColors.mintSoft,
                          child: Text(
                            JovxCardStrings.outOfStock,
                            style: TextStyle(
                              color: JovxColors.evergreen,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (favorite != null)
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: _FavoriteButton(
                        favorite: favorite!,
                        onTap: onFavoriteTap,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: _line(scaler, _sellerSize),
                    child: Row(
                      children: [
                        Expanded(
                          child: _text(
                            seller,
                            _sellerSize,
                            const TextStyle(
                              color: JovxColors.emerald,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (views != null) ...[
                          const Icon(
                            Icons.visibility_outlined,
                            size: 13,
                            color: JovxColors.gray,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '$views',
                            semanticsLabel: JovxCardStrings.views(views!),
                            style: const TextStyle(
                              fontSize: _sellerSize,
                              color: JovxColors.gray,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  _text(
                    name,
                    _nameSize,
                    _nameStyle,
                    lines: 2,
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: _line(scaler, _priceSize),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            priceText ?? storeMoney(price),
                            style: const TextStyle(
                              color: JovxColors.evergreen,
                              fontSize: _priceSize,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.2,
                            ),
                          ),
                          if (_hasOldPrice) ...[
                            const SizedBox(width: 6),
                            Text(
                              storeMoney(oldPrice!),
                              style: const TextStyle(
                                color: JovxColors.gray,
                                decoration: TextDecoration.lineThrough,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: footerHeight ?? _pointsHeight(scaler),
                    child: footer ?? (points > 0 ? _points() : null),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return onTap == null ? card : _PressScale(child: card);
  }

  Widget _points() => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEFC2),
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.stars_rounded, size: 13, color: Color(0xFFA56F34)),
          const SizedBox(width: 4),
          Flexible(
            child: _text(
              JovxCardStrings.points(JovxCurrency.formatNumber(points)),
              _pointsSize,
              const TextStyle(color: _forest, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );

  /// Lines of a fixed height, whatever the font, so [heightFor] holds.
  static Widget _text(
    String value,
    double size,
    TextStyle style, {
    int lines = 1,
  }) => Text(
    value,
    maxLines: lines,
    overflow: TextOverflow.ellipsis,
    strutStyle: StrutStyle(
      fontSize: size,
      height: _lineHeight,
      forceStrutHeight: true,
    ),
    style: style.copyWith(fontSize: size, height: _lineHeight),
  );

  static const _nameStyle = TextStyle(
    color: JovxColors.ink,
    fontWeight: FontWeight.w700,
  );
  static const _gold = Color(0xFFE8C66B);
  static const _forest = Color(0xFF07543B);
}

class _Badge extends StatelessWidget {
  final Color color;
  final Widget child;
  const _Badge({required this.color, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );
}

class _FavoriteButton extends StatelessWidget {
  final bool favorite;
  final VoidCallback? onTap;
  const _FavoriteButton({required this.favorite, required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: Semantics(
      button: true,
      label: favorite
          ? JovxCardStrings.removeFavorite
          : JovxCardStrings.addFavorite,
      child: InkWell(
        key: const Key('product-card-favorite'),
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Center(
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .94),
              shape: BoxShape.circle,
            ),
            child: Icon(
              favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 17,
              color: JovxColors.evergreen,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Shrinks the card a little while a finger is on it.
class _PressScale extends StatefulWidget {
  final Widget child;
  const _PressScale({required this.child});

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _pressed ? .985 : 1,
      duration: JovxMotionSpec.fast,
      child: widget.child,
    ),
  );
}
