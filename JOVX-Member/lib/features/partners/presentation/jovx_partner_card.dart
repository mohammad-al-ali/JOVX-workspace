import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_card_strings.dart';
import '../../../core/widgets/jovx_media_frame.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../partner_ratings/presentation/partner_rating_badge.dart';
import '../domain/partner_directory.dart';
import '../domain/partner_experience_utils.dart' show partnerDistanceText;
import 'partner_card_parts.dart';
import 'partner_tier_frame.dart';

/// The one partner card of the app, on Home and on the Partners page: the
/// cover picture in its tier frame with the discount and the favourite heart,
/// then the name, one line about the partner and the rating line.
///
/// Its height depends only on its width, the text size and [ratingLine], so a
/// grid or a strip can size every card the same with [heightFor].
class JovxPartnerCard extends StatelessWidget {
  static const _nameSize = 14.0;
  static const _nameHeight = 1.3;
  static const _subtitleSize = 12.0;
  static const _subtitleHeight = 1.3;

  final PartnerSummary partner;
  final PartnerTier? tier;
  final double discountPercent;

  /// One line under the name, such as the category and branches or the
  /// distance. Empty leaves the line blank.
  final String subtitle;
  final double? ratingAverage;
  final int ratingCount;

  /// Whether the card has the rating line, empty for an unrated partner.
  final bool ratingLine;

  /// Whether the partner is a favourite; null hides the heart.
  final bool? favorite;

  /// Null shows the heart without letting it be pressed (signed out).
  final VoidCallback? onFavoriteTap;
  final VoidCallback onTap;

  const JovxPartnerCard({
    super.key,
    required this.partner,
    required this.discountPercent,
    required this.subtitle,
    required this.onTap,
    this.tier,
    this.ratingAverage,
    this.ratingCount = 0,
    this.ratingLine = false,
    this.favorite,
    this.onFavoriteTap,
  });

  /// The width of every partner card on a screen [screenWidth] wide: half of
  /// the page inside its 16 margins, or all of it on a very narrow phone.
  /// Home's strip and the Partners grid both use it, so the cards match.
  static double widthFor(double screenWidth) {
    final content = screenWidth - 32;
    return content < 305 ? content : (content - 10) / 2;
  }

  /// The line under the name: the category, then the distance when known.
  static String subtitleFor(String category, double? distanceKm) => [
    if (category.trim().isNotEmpty) category.trim(),
    if (distanceKm != null) partnerDistanceText(distanceKm),
  ].join(' · ');

  /// The card's height at [width]: picture plus text.
  static double heightFor(
    double width,
    TextScaler scaler, {
    required bool ratingLine,
  }) =>
      width / JovxMediaPolicy.partnerCover.aspectRatio +
      8 +
      _line(scaler, _nameSize, _nameHeight) +
      2 +
      _line(scaler, _subtitleSize, _subtitleHeight) +
      (ratingLine ? PartnerRatingLine.heightFor(scaler) : 0) +
      10 +
      2; // Border.

  static double _line(TextScaler scaler, double size, double height) =>
      (scaler.scale(size) * height).ceilToDouble();

  @override
  Widget build(BuildContext context) {
    final inset = tier == null ? 0.0 : 6.0;
    return Material(
      color: JovxColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        side: const BorderSide(color: JovxColors.lightGray),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            JovxMediaFrame(
              policy: JovxMediaPolicy.partnerCover,
              borderRadius: BorderRadius.zero,
              builder: (context, fit, alignment) => Stack(
                fit: StackFit.expand,
                children: [
                  PartnerCoverImage(
                    partner: partner,
                    fit: fit,
                    alignment: alignment,
                  ),
                  if (tier != null)
                    Positioned.fill(child: PartnerTierFrame(tier: tier!)),
                  if (discountPercent > 0)
                    PositionedDirectional(
                      bottom: 8 + inset,
                      start: 8 + inset,
                      child: _DiscountPill(discountPercent),
                    ),
                  if (favorite != null)
                    PositionedDirectional(
                      top: inset,
                      end: inset,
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
                  _text(
                    partner.name,
                    _nameSize,
                    _nameHeight,
                    const TextStyle(
                      color: JovxColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _text(
                    subtitle,
                    _subtitleSize,
                    _subtitleHeight,
                    const TextStyle(color: JovxColors.gray),
                  ),
                  if (ratingLine)
                    PartnerRatingLine(
                      average: ratingAverage,
                      count: ratingCount,
                      alignment: AlignmentDirectional.centerStart,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One line of a fixed height, whatever the font, so [heightFor] holds.
  static Widget _text(
    String value,
    double size,
    double height,
    TextStyle style,
  ) => Text(
    value,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    strutStyle: StrutStyle(
      fontSize: size,
      height: height,
      forceStrutHeight: true,
    ),
    style: style.copyWith(fontSize: size, height: height),
  );
}

class _DiscountPill extends StatelessWidget {
  final double percent;
  const _DiscountPill(this.percent);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: JovxColors.evergreen,
      borderRadius: BorderRadius.circular(JovxRadii.pill),
    ),
    child: Text(
      '${partnerCardPercent(percent)}%',
      textDirection: TextDirection.ltr,
      style: const TextStyle(
        color: Color(0xFFFFF9EE),
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _FavoriteButton extends StatelessWidget {
  final bool favorite;
  final VoidCallback? onTap;
  const _FavoriteButton({required this.favorite, required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: JovxComponentMetrics.touchTarget,
    child: Semantics(
      button: true,
      label: favorite
          ? JovxCardStrings.removeFavorite
          : JovxCardStrings.addFavorite,
      child: InkWell(
        key: const Key('partner-card-favorite'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
        child: Center(
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: JovxColors.mintSoft.withValues(alpha: .94),
              shape: BoxShape.circle,
              border: Border.all(color: JovxColors.lightGray),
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

/// "15" or "12.5": a whole discount without decimals.
String partnerCardPercent(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(1);

