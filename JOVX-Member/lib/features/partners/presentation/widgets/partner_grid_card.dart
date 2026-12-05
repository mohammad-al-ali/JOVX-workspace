import 'package:flutter/material.dart';

import '../../../../core/app/jovx_controller.dart';
import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_component_metrics.dart';
import '../../../../core/design/jovx_radius.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../../../core/widgets/jovx_media_frame.dart';
import '../../../../core/widgets/jovx_snack.dart';
import '../../../catalog/data/catalog_repository.dart';
import '../../../partner_ratings/presentation/partner_rating_badge.dart';
import '../../domain/partner_directory.dart';
import '../../domain/partner_experience_utils.dart';
import '../partner_card_parts.dart';
import '../partner_cover_template.dart';
import '../partner_tier_frame.dart';

/// One partner of the partners grid: picture with its discount and tier
/// frame, name, kind, rating line and distance.
class PartnerGridCard extends StatelessWidget {
  final JovxController controller;
  final PartnerSummary partner;
  final double? distance;
  final PartnerTier? tier;
  final double? ratingAverage;
  final int ratingCount;

  /// Whether the card has the rating line under the name.
  final bool ratingLine;
  final VoidCallback onTap;

  const PartnerGridCard({
    super.key,
    required this.controller,
    required this.partner,
    required this.distance,
    this.tier,
    this.ratingAverage,
    this.ratingCount = 0,
    this.ratingLine = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final favorite =
        controller.experience?.favorites.contains(partner.id) == true;

    return Material(
      color: JovxColors.white,
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: JovxColors.lightGray),
            borderRadius: BorderRadius.circular(JovxRadii.lg),
          ),
          child: Column(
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
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x08000000), Color(0x4A000000)],
                        ),
                      ),
                    ),
                    if (tier != null)
                      Positioned.fill(child: PartnerTierFrame(tier: tier!)),
                    Positioned(
                      top: 9,
                      right: 9,
                      child: _DiscountBadge(partner: partner),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: SizedBox.square(
                        dimension: JovxComponentMetrics.touchTarget,
                        child: Semantics(
                          button: true,
                          label: favorite
                              ? JovxPartnersPageStrings.removeFavorite
                              : JovxPartnersPageStrings.addFavorite,
                          child: InkWell(
                            onTap: controller.loggedIn
                                ? () async {
                                    final ok = await controller.toggleFavorite(
                                      partner.id,
                                    );
                                    if (!ok &&
                                        context.mounted &&
                                        controller.experienceError.isNotEmpty) {
                                      showJovxSnack(
                                        context,
                                        controller.experienceError,
                                      );
                                    }
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(JovxRadii.pill),
                            child: Center(
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: JovxColors.mintSoft.withValues(
                                    alpha: .94,
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: JovxColors.lightGray,
                                  ),
                                ),
                                child: Icon(
                                  favorite
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 17,
                                  color: JovxColors.evergreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(9, 9, 9, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              partner.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: JovxColors.ink,
                                fontSize: 16.2,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              partnerProfileSubtitle(partner),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: JovxColors.gray,
                                fontSize: 12.7,
                                height: 1.05,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (ratingLine)
                              PartnerRatingLine(
                                average: ratingAverage,
                                count: ratingCount,
                              ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      height: 20 + MediaQuery.textScalerOf(context).scale(9.5),
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: JovxColors.lightGray),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            size: 11,
                            color: JovxColors.gray,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              distance == null
                                  ? JovxPartnersPageStrings.distanceUnknown
                                  : partnerDistanceText(distance!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9.5,
                                color: JovxColors.gray,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The discount on the partner's picture.
class _DiscountBadge extends StatelessWidget {
  final PartnerSummary partner;

  const _DiscountBadge({required this.partner});

  @override
  Widget build(BuildContext context) {
    final percent = '${partnerDiscountText(partner.discount)}%';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: PartnerCoverTemplate.discountBackground(partner.name),
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Text(
        percent,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          color: PartnerCoverTemplate.discountForeground(partner.name),
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

/// "15" or "12.5", for a discount percent.
String partnerDiscountText(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}
