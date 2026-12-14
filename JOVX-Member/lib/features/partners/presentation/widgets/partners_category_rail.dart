import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_motion.dart';
import '../../../../core/design/jovx_radius.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../domain/partner_directory.dart';

/// Which chip of the rail is on.
sealed class PartnersChip {
  const PartnersChip();
}

class AllPartnersChip extends PartnersChip {
  const AllPartnersChip();

  @override
  bool operator ==(Object other) => other is AllPartnersChip;

  @override
  int get hashCode => (AllPartnersChip).hashCode;
}

class FeaturedPartnersChip extends PartnersChip {
  const FeaturedPartnersChip();

  @override
  bool operator ==(Object other) => other is FeaturedPartnersChip;

  @override
  int get hashCode => (FeaturedPartnersChip).hashCode;
}

class CategoryPartnersChip extends PartnersChip {
  final String categoryId;
  const CategoryPartnersChip(this.categoryId);

  @override
  bool operator ==(Object other) =>
      other is CategoryPartnersChip && other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(CategoryPartnersChip, categoryId);
}

/// One row of chips: "all", "featured" (when some partner has a tier), then
/// the categories administration made visible, in its order.
class PartnersCategoryRail extends StatelessWidget {
  final List<StoreCategory> categories;
  final PartnersChip selected;

  /// Null shows no number: it is not known.
  final int? allCount;

  /// Null hides the chip: no partner is gold, silver or bronze.
  final int? featuredCount;
  final ValueChanged<PartnersChip> onSelected;

  const PartnersCategoryRail({
    super.key,
    required this.categories,
    required this.selected,
    required this.allCount,
    required this.featuredCount,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      _Chip(
        key: const Key('partners-chip-all'),
        label: JovxPartnersPageStrings.all,
        count: allCount,
        icon: const Icon(Icons.grid_view_rounded, size: 16),
        selected: selected is AllPartnersChip,
        onTap: () => onSelected(const AllPartnersChip()),
      ),
      if (featuredCount != null)
        _Chip(
          key: const Key('partners-chip-featured'),
          label: JovxPartnersPageStrings.featured,
          count: featuredCount,
          icon: const Icon(Icons.workspace_premium_rounded, size: 16),
          selected: selected is FeaturedPartnersChip,
          onTap: () => onSelected(const FeaturedPartnersChip()),
        ),
      for (final category in categories)
        _Chip(
          key: ValueKey('partners-chip-${category.id}'),
          label: category.name,
          count: category.storeCount,
          icon: _CategoryIcon(url: category.iconUrl),
          selected: switch (selected) {
            CategoryPartnersChip(:final categoryId) =>
              categoryId == category.id,
            _ => false,
          },
          onTap: () => onSelected(CategoryPartnersChip(category.id)),
        ),
    ];
    return SizedBox(
      height: 26 + MediaQuery.textScalerOf(context).scale(14),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (_, index) => chips[index],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final int? count;
  final Widget icon;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    super.key,
    required this.label,
    required this.count,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? JovxColors.white : JovxColors.ink;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? JovxColors.evergreen : JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(JovxRadii.pill),
          child: AnimatedContainer(
            duration: JovxMotionSpec.normal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(JovxRadii.pill),
              border: Border.all(
                color: selected ? JovxColors.evergreen : JovxColors.lightGray,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTheme(
                  data: IconThemeData(
                    color: selected ? JovxColors.white : JovxColors.emerald,
                  ),
                  child: icon,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                if (count case final number?) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? JovxColors.white.withValues(alpha: .18)
                          : JovxColors.mintSoft,
                      borderRadius: BorderRadius.circular(JovxRadii.pill),
                    ),
                    child: Text(
                      '$number',
                      style: TextStyle(
                        color: foreground,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The picture administration uploaded for the category; a plain icon
/// without one, or when it does not load.
class _CategoryIcon extends StatelessWidget {
  final String? url;
  const _CategoryIcon({required this.url});

  @override
  Widget build(BuildContext context) {
    const fallback = Icon(Icons.storefront_outlined, size: 16);
    final value = url;
    if (value == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        value,
        width: 18,
        height: 18,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
