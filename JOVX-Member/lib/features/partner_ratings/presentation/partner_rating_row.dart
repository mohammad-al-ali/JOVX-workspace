import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../domain/partner_ratings_repository.dart';
import 'rating_stars.dart';

/// One rating: who, how many stars, why (when given) and when.
class PartnerRatingRow extends StatelessWidget {
  const PartnerRatingRow({super.key, required this.item});

  final PartnerRatingItem item;

  @override
  Widget build(BuildContext context) {
    final reason = item.reasonLabel?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.memberName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: JovxColors.ink, fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _date(item.updatedAt),
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: JovxColors.gray, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 4),
          RatingStars(value: item.stars.toDouble(), size: 15),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(reason, style: const TextStyle(color: JovxColors.gray, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

String _date(DateTime value) {
  String two(int part) => part.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)}/${value.year}';
}
