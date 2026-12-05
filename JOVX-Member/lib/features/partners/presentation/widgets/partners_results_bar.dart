import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_radius.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../domain/partner_directory.dart';
import 'partners_filter_sheet.dart';
import 'partners_sort_sheet.dart';

/// The filters of the sheet that are on, each removable, and "clear all".
class PartnersActiveFilters extends StatelessWidget {
  final PartnersFilterChoice choice;
  final VoidCallback onRemoveTier;
  final VoidCallback onRemoveOpenNow;
  final VoidCallback onRemoveFavorites;
  final VoidCallback onClearAll;

  const PartnersActiveFilters({
    super.key,
    required this.choice,
    required this.onRemoveTier,
    required this.onRemoveOpenNow,
    required this.onRemoveFavorites,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final tier = PartnersFilterChoice.tierOfSheet(choice.tier);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (tier != DirectoryTierFilter.any)
          _Removable(
            key: const Key('partners-active-tier'),
            label: tierFilterLabel(tier),
            onRemove: onRemoveTier,
          ),
        if (choice.openNow)
          _Removable(
            key: const Key('partners-active-open-now'),
            label: JovxPartnersPageStrings.openNow,
            onRemove: onRemoveOpenNow,
          ),
        if (choice.favoritesOnly)
          _Removable(
            key: const Key('partners-active-favorites'),
            label: JovxPartnersPageStrings.favoritesOnly,
            onRemove: onRemoveFavorites,
          ),
        if (choice.count > 1)
          TextButton(
            key: const Key('partners-active-clear'),
            onPressed: onClearAll,
            child: const Text(JovxPartnersPageStrings.clearAll),
          ),
      ],
    );
  }
}

class _Removable extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _Removable({super.key, required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) => InputChip(
    label: Text(label),
    labelStyle: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: JovxColors.evergreen,
    ),
    backgroundColor: JovxColors.mintSoft,
    side: BorderSide.none,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(JovxRadii.pill),
    ),
    visualDensity: VisualDensity.compact,
    deleteIconColor: JovxColors.evergreen,
    deleteButtonTooltipMessage: JovxPartnersPageStrings.removeFilter,
    onDeleted: onRemove,
  );
}

/// "N partners", then the order and the map.
class PartnersResultsBar extends StatelessWidget {
  /// Null while the count is not known yet.
  final int? count;
  final DirectorySort sort;
  final bool locating;

  /// Null disables the button.
  final VoidCallback? onSort;
  final VoidCallback onMap;

  const PartnersResultsBar({
    super.key,
    required this.count,
    required this.sort,
    required this.locating,
    required this.onSort,
    required this.onMap,
  });

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);
    return Row(
      children: [
        Expanded(
          child: Text(
            count == null ? '' : JovxPartnersPageStrings.partnersCount(count!),
            key: const Key('partners-count'),
            style: const TextStyle(
              color: JovxColors.gray,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextButton.icon(
          key: const Key('partners-sort'),
          onPressed: locating ? null : onSort,
          icon: locating
              ? const SizedBox.square(
                  dimension: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.swap_vert_rounded, size: 18),
          label: Text(
            locating ? JovxPartnersPageStrings.locating : sortLabel(sort),
            style: style,
          ),
        ),
        TextButton.icon(
          key: const Key('partners-map'),
          onPressed: onMap,
          icon: const Icon(Icons.map_outlined, size: 18),
          label: const Text(JovxPartnersPageStrings.map, style: style),
        ),
      ],
    );
  }
}
