import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';

import 'store_syp.dart';

class StoreProductThumbnail extends StatelessWidget {
  final Map<String, dynamic> product;
  final double? size;

  const StoreProductThumbnail({super.key, required this.product, this.size});

  @override
  Widget build(BuildContext context) {
    final urls = storeImageUrls(product);
    Widget candidate(int index) {
      if (index >= urls.length) {
        return ColoredBox(
          color: AdminPalette.softGray,
          child: Center(child: Icon(
            urls.isEmpty ? Icons.image_outlined : Icons.broken_image_outlined,
            size: size == null ? 54 : 28,
          )),
        );
      }
      return Image.network(
        urls[index],
        key: ValueKey(urls[index]),
        fit: BoxFit.cover,
        cacheWidth: size == null ? 1080 : (size! * 3).round(),
        errorBuilder: (_, _, _) => candidate(index + 1),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(width: size, height: size, child: candidate(0)),
    );
  }
}

class StoreProductPrices extends StatelessWidget {
  final Map<String, dynamic> product;

  const StoreProductPrices({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final member = product['member_price_syp'];
    final saving = storeSaving(product['list_price_syp'], member);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('عام ${storeMoney(product['list_price_syp'])}'),
        if (product['seller_type'] == 'partner') Text('${product['view_count'] ?? 0} مشاهدة'),
        if (product['seller_type'] == 'partner' || (product['specs'] as Map?)?.containsKey('partner_reward_points') == true) Text('مكافأة القطعة: ${(product['specs'] as Map?)?['partner_reward_points'] ?? 0} نقطة'),
        Text('عضو ${member == null ? '—' : storeMoney(member)}'),
        Text('التوفير ${saving == null ? '—' : storeMoney(saving)}'),
      ],
    );
  }
}
