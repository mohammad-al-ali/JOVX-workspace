import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_card_strings.dart';
import '../../../core/localization/jovx_partners_page_strings.dart';
import '../../../core/widgets/jovx_media_frame.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../partner_ratings/presentation/partner_rating_badge.dart';
import '../domain/partner_directory.dart';
import '../domain/partner_experience_utils.dart' show partnerDistanceText;
import 'partner_card_parts.dart';
import 'partner_tier_frame.dart';

/// The one partner card of the app, on Home and on the Partners page: the
/// cover picture in its tier frame with the discount, the favourite heart and,
/// when the distance is known, the distance capsule, then the name, one line
/// about the partner and the rating line.
///
/// The capsule («يبعد 1.2 كم») sits in the picture's top start corner: the
/// heart is on the top end, the discount on the bottom start, and at the
/// narrowest two-column card the bottom end has no room beside the discount.
/// It is a solid pill that stays clear of the heart and, on a gold partner,
/// below the crown. It never changes the card's height.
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

  /// One line under the name, such as the category. Empty leaves it blank.
  final String subtitle;

  /// The distance to the partner in kilometres, from the server; null shows no
  /// capsule.
  final double? distanceKm;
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
    this.distanceKm,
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
                  if (distanceKm != null)
                    _DistanceCapsule(
                      distanceKm: distanceKm!,
                      tier: tier,
                      inset: inset,
                      hasHeart: favorite != null,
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

/// «يبعد 1.2 كم» on a solid white pill, in the picture's top start corner.
///
/// Its text follows the text size up to x1.3 and is never wider than the room
/// between the corner and the heart: beyond that it shrinks to fit, so the
/// picture, which has a fixed height, never overflows. On a gold partner it
/// starts below the crown. The heart's whole touch square (48) is kept free.
class _DistanceCapsule extends StatelessWidget {
  static const _gap = 4.0;
  static const _maxTextScale = 1.3;

  final double distanceKm;
  final PartnerTier? tier;
  final double inset;
  final bool hasHeart;

  const _DistanceCapsule({
    required this.distanceKm,
    required this.tier,
    required this.inset,
    required this.hasHeart,
  });

  @override
  Widget build(BuildContext context) {
    final label = JovxPartnersPageStrings.distanceAway(
      partnerDistanceText(distanceKm),
    );
    return Positioned.fill(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            final start = 8 + inset;
            final top = tier == PartnerTier.gold
                ? math.max(
                    8 + inset,
                    PartnerTierFramePainter.crownBottom(size) + 2,
                  )
                : 8 + inset;
            final end = hasHeart
                ? inset + JovxComponentMetrics.touchTarget + _gap
                : 8 + inset;
            final maxWidth = math.max(0.0, size.width - start - end);
            return Stack(
              children: [
                PositionedDirectional(
                  top: top,
                  start: start,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: _maxTextScale,
                      child: Container(
                        key: const Key('partner-card-distance'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: JovxColors.white,
                          borderRadius: BorderRadius.circular(JovxRadii.pill),
                          border: Border.all(color: JovxColors.lightGray),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 13,
                                color: JovxColors.evergreen,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                label,
                                maxLines: 1,
                                style: const TextStyle(
                                  color: JovxColors.ink,
                                  fontSize: 11,
                                  height: 1.25,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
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
