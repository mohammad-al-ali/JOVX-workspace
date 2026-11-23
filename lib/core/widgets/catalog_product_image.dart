import 'package:flutter/material.dart';

import 'jovx_cached_network_image.dart';

/// Downloaded photos for the explicitly seeded demo products only.
/// A new administrator-supplied URL always takes precedence over these photos.
class CatalogProductImage extends StatelessWidget {
  final String productCode;
  final String imageUrl;
  final Widget Function() fallbackBuilder;
  final BoxFit fit;

  const CatalogProductImage({
    super.key,
    required this.productCode,
    required this.imageUrl,
    required this.fallbackBuilder,
    this.fit = BoxFit.cover,
  });

  static const _photos = <String, (String, String)>{
    'TEST-261001-BREAD': ('bread', 'photo-1710444448930-85ce405eb20f'),
    'TEST-261001-TOAST': ('toast', 'photo-1552056413-b8b5eed0170b'),
    'TEST-261001-JUICE': ('juice', 'photo-1577680716097-9a565ddc2007'),
    'TEST-261001-WATER': ('water', 'photo-1595994195534-d5219f02f99f'),
    'TEST-261001-RICE': ('rice', '31555433'),
    'TEST-261001-SUGAR': ('sugar', 'photo-1769259397222-33e425659c43'),
    'test-points-261001-cup': ('cup', '6312237'),
    'test-points-261001-bag': ('bag', '9869067'),
    'test-points-261001-bottle': ('bottle', '11031202'),
  };

  @override
  Widget build(BuildContext context) {
    final photo = _photos[productCode];
    final url = imageUrl.trim();
    Widget localOrIcon() => photo == null
        ? fallbackBuilder()
        : Image.asset(
            'assets/catalog_demo/${photo.$1}.jpg',
            fit: fit,
            alignment: const Alignment(0, .3),
            cacheWidth: 640,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => fallbackBuilder(),
          );
    final uri = Uri.tryParse(url);
    final isBundledSource = photo != null && uri != null &&
        ((uri.host == 'images.unsplash.com' &&
          uri.path == '/${photo.$2}') ||
         (uri.host == 'images.pexels.com' &&
          uri.pathSegments.length >= 2 &&
          uri.pathSegments[0] == 'photos' &&
          uri.pathSegments[1] == photo.$2));
    if (url.isEmpty || isBundledSource) return localOrIcon();
    return JovxCachedNetworkImage(
      url: url,
      fit: fit,
      cacheWidth: 640,
      networkWidth: 640,
      errorBuilder: localOrIcon,
    );
  }
}
