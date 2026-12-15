import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/network/jovx_image_headers.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../catalog/data/catalog_repository.dart';

/// The partner's cover picture, or its category icon when it has none.
class PartnerCoverImage extends StatelessWidget {
  final PartnerSummary partner;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  /// The metal the category icon is drawn in on a tier card; null keeps the
  /// app's own colour.
  final Gradient? iconGradient;

  const PartnerCoverImage({
    super.key,
    required this.partner,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.iconGradient,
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

  Widget _mark(IconData icon) {
    final metal = iconGradient;
    if (metal == null) {
      return Icon(icon, size: 21, color: JovxColors.warmAccent);
    }
    return Center(
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: metal.createShader,
        child: Icon(icon, size: 21, color: JovxColors.white),
      ),
    );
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
              child: _mark(icon),
            ),
          ),
        ],
      ),
    );
  }
}
