import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_component_metrics.dart';
import '../../../../core/design/jovx_motion.dart';
import '../../../../core/design/jovx_radius.dart';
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
/// and a line running to the edge. The whole row is a button that collapses or
/// opens the tier's cards (owner decision 2026-12-14); the arrow is the one
/// Material's `ExpansionTile` uses (a down chevron that turns half a round when
/// open), so it needs no mirroring in right-to-left.
class PartnersTierHeading extends StatelessWidget {
  /// The arrow turns by half a round, as the tile's does.
  static const arrowTurnsWhenOpen = 0.5;

  final PartnerTier? tier;
  final bool expanded;
  final VoidCallback onToggle;

  const PartnersTierHeading({
    super.key,
    required this.tier,
    required this.expanded,
    required this.onToggle,
  });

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
      button: true,
      expanded: expanded,
      label: titleFor(tier),
      value: expanded
          ? JovxPartnersPageStrings.tierSectionExpanded
          : JovxPartnersPageStrings.tierSectionCollapsed,
      hint: expanded
          ? JovxPartnersPageStrings.tierSectionCollapseHint
          : JovxPartnersPageStrings.tierSectionExpandHint,
      excludeSemantics: true,
      onTap: onToggle,
      // Its own Material, so the ripple shows above the page's background.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const Key('partners-tier-toggle'),
          onTap: onToggle,
          borderRadius: BorderRadius.circular(JovxRadii.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: JovxComponentMetrics.touchTarget,
            ),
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
                // On a narrow screen or with large text the title gives way
                // first.
                Flexible(
                  flex: 3,
                  child: Text(
                    titleFor(tier),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JovxTypography.title.copyWith(
                      color: color,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 1.2,
                    color: color.withValues(alpha: .28),
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedRotation(
                  key: const Key('partners-tier-arrow'),
                  turns: expanded ? arrowTurnsWhenOpen : 0,
                  duration: JovxMotionSpec.normal,
                  child: Icon(Icons.expand_more_rounded, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
