import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_typography.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../domain/partner_directory.dart';
import '../partner_tier_frame.dart';

/// One tier's run of partners in the list (null tier: regular partners).
typedef PartnerTierGroup<T> = ({PartnerTier? tier, List<T> rows});

/// Splits [rows] into one group per tier, so the page can put a clear
/// heading between gold, silver, bronze and the other partners (owner request
/// 2026-12-13). The server already sends the tiers first in the recommended
/// order; this only cuts where the tier changes.
///
/// Returns a single group when the tiers are mixed through the list (another
/// sort, such as nearest) or when there is only one tier: headings would
/// then say nothing.
List<PartnerTierGroup<T>> partnerTierGroups<T>(
  List<T> rows,
  PartnerTier? Function(T row) tierOf,
) {
  final groups = <PartnerTierGroup<T>>[];
  for (final row in rows) {
    final tier = tierOf(row);
    if (groups.isNotEmpty && groups.last.tier == tier) {
      groups.last.rows.add(row);
    } else {
      // A tier seen again further down: the list is not grouped by tier.
      if (groups.any((group) => group.tier == tier)) {
        return [(tier: null, rows: List.of(rows))];
      }
      groups.add((tier: tier, rows: [row]));
    }
  }
  if (groups.length < 2) return [(tier: null, rows: List.of(rows))];
  return groups;
}

/// The heading above one tier's partners: the tier's metal colour, its name
/// and a line running to the edge.
class PartnersTierHeading extends StatelessWidget {
  final PartnerTier? tier;
  const PartnersTierHeading({super.key, required this.tier});

  static String titleFor(PartnerTier? tier) => switch (tier) {
    PartnerTier.gold => JovxPartnersPageStrings.tierSectionGold,
    PartnerTier.silver => JovxPartnersPageStrings.tierSectionSilver,
    PartnerTier.bronze => JovxPartnersPageStrings.tierSectionBronze,
    null => JovxPartnersPageStrings.tierSectionOthers,
  };

  static Color colorFor(PartnerTier? tier) => switch (tier) {
    PartnerTier.gold => PartnerTierFramePainter.goldDark,
    PartnerTier.silver => const Color(0xFF6F7A83),
    PartnerTier.bronze => PartnerTierFramePainter.bronze,
    null => JovxColors.evergreen,
  };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(tier);
    return Semantics(
      header: true,
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: .45)),
            ),
            child: Icon(
              tier == null
                  ? Icons.storefront_outlined
                  : Icons.workspace_premium_rounded,
              color: color,
              size: 17,
            ),
          ),
          const SizedBox(width: 8),
          // On a narrow screen or with large text the title gives way first.
          Flexible(
            flex: 3,
            child: Text(
              titleFor(tier),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: JovxTypography.title.copyWith(color: color, fontSize: 16),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(height: 1.2, color: color.withValues(alpha: .28)),
          ),
        ],
      ),
    );
  }
}
