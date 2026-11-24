import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/design/jovx_spacing.dart';

/// Prefer the original image; retain thumbnails as recovery candidates.
List<String> partnerProductImageUrls(Map<String, dynamic> product) {
  final images = (product['images'] as List? ?? const []).whereType<Map>().toList();
  final values = <Object?>[
    product['primaryImage'], product['primary_image'], product['image_url'], product['imageUrl'],
    for (final image in images) ...[image['url'], image['image_url']],
    product['primaryThumb'], product['primary_thumb'],
    for (final image in images) ...[image['thumbUrl'], image['thumb_url']],
  ];
  return values.map((v) => v?.toString().trim() ?? '').where((url) {
    final uri = Uri.tryParse(url);
    return uri != null && const {'https', 'http'}.contains(uri.scheme) && uri.host.isNotEmpty;
  }).toSet().toList();
}

class PartnerProductImage extends StatelessWidget {
  const PartnerProductImage({super.key, required this.product, required this.fallback, this.preview = false});
  final Map<String, dynamic> product;
  final Widget fallback;
  final bool preview;
  @override
  Widget build(BuildContext context) {
    final urls = partnerProductImageUrls(product);
    Widget candidate(int index) {
      if (index >= urls.length) return fallback;
      return JovxCachedNetworkImage(
        key: ValueKey('${urls[index]}:$preview'), url: urls[index],
        fit: BoxFit.contain, cacheWidth: preview ? 1800 : 900,
        networkWidth: preview ? 1800 : 900,
        errorBuilder: () => candidate(index + 1),
        placeholderBuilder: () => const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(height: 8), Text('جارٍ تحميل الصورة'),
        ])),
      );
    }
    final image = ColoredBox(color: Colors.white, child: SizedBox.expand(child: candidate(0)));
    if (preview || urls.isEmpty) return image;
    return Semantics(button: true, label: 'تكبير صورة ${product['name'] ?? 'المنتج'}',
      child: InkWell(onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Scaffold(
        appBar: AppBar(title: Text('${product['name'] ?? 'صورة المنتج'}')),
        body: Column(children: [
          const Padding(padding: EdgeInsets.all(JovxSpacing.sm), child: Text('كبّر الصورة بإصبعين لرؤية التفاصيل')),
          Expanded(child: InteractiveViewer(minScale: 1, maxScale: 4,
            child: PartnerProductImage(product: product, fallback: fallback, preview: true))),
        ]),
      ))), child: Stack(fit: StackFit.expand, children: [image,
        const Positioned(bottom: 8, right: 8, child: Chip(avatar: Icon(Icons.zoom_in, size: 18), label: Text('تكبير الصورة'))),
      ])));
  }
}
