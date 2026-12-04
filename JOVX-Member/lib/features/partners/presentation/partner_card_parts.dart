import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/network/jovx_image_headers.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../catalog/data/catalog_repository.dart';
import '../domain/partner_directory.dart';

/// Gold, silver or bronze, as a small pill. Shared by the partners grid and
/// the Home featured partners strip.
class PartnerTierBadge extends StatelessWidget {
  final PartnerTier tier;
  const PartnerTierBadge({super.key, required this.tier});

  @override
  Widget build(BuildContext context) {
    final (label, fill, ink) = switch (tier) {
      PartnerTier.gold => (
        'ذهبي',
        const Color(0xFFE8C66B),
        const Color(0xFF4A3510),
      ),
      PartnerTier.silver => (
        'فضي',
        const Color(0xFFDCE1E6),
        const Color(0xFF33404A),
      ),
      PartnerTier.bronze => (
        'برونزي',
        const Color(0xFFE3B08A),
        const Color(0xFF4F2A12),
      ),
    };
    return Container(
      key: ValueKey('partner-tier-${tier.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.workspace_premium_rounded, size: 13, color: ink),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The partner's cover picture, or its category icon when it has none.
class PartnerCoverImage extends StatelessWidget {
  final PartnerSummary partner;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  const PartnerCoverImage({
    super.key,
    required this.partner,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    if (partner.imageUrl.trim().isNotEmpty) {
      return JovxCachedNetworkImage(
        url: partner.imageUrl,
        headers: jovxImageHeaders(partner.imageUrl),
        fit: fit,
        alignment: alignment,
        filterQuality: FilterQuality.medium,
        cacheWidth: 520,
        networkWidth: 620,
        placeholderBuilder: _fallback,
        errorBuilder: _fallback,
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final icon = switch (partner.category) {
      'الطعام' => Icons.restaurant_rounded,
      'الهواتف' => Icons.smartphone_rounded,
      'الصحة' => Icons.health_and_safety_rounded,
      'الجمال' => Icons.spa_rounded,
      'التعليم' => Icons.school_rounded,
      'الترفيه' => Icons.sports_esports_rounded,
      'التسوق' => Icons.shopping_bag_rounded,
      'الخدمات' => Icons.handyman_rounded,
      _ => Icons.storefront_rounded,
    };

    return DecoratedBox(
      decoration: const BoxDecoration(color: JovxColors.mintSoft),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -18,
            bottom: -24,
            child: Icon(
              icon,
              size: 96,
              color: JovxColors.evergreen.withValues(alpha: .045),
            ),
          ),
          Center(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: JovxColors.evergreen,
                borderRadius: BorderRadius.circular(13),
                boxShadow: JovxShadows.softLift,
              ),
              child: Icon(icon, size: 21, color: JovxColors.warmAccent),
            ),
          ),
        ],
      ),
    );
  }
}
