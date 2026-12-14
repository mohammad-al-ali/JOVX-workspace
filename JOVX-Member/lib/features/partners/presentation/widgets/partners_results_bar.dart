import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../domain/partner_directory.dart';
import 'partners_sort_sheet.dart';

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
