import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../domain/partner_directory.dart';

String sortLabel(DirectorySort sort) => switch (sort) {
  DirectorySort.recommended => JovxPartnersPageStrings.sortRecommended,
  DirectorySort.nearest => JovxPartnersPageStrings.sortNearest,
  DirectorySort.discount => JovxPartnersPageStrings.sortDiscount,
  DirectorySort.name => JovxPartnersPageStrings.sortName,
};

IconData sortIcon(DirectorySort sort) => switch (sort) {
  DirectorySort.recommended => Icons.auto_awesome_rounded,
  DirectorySort.nearest => Icons.near_me_outlined,
  DirectorySort.discount => Icons.percent_rounded,
  DirectorySort.name => Icons.sort_by_alpha_rounded,
};

/// The chosen order, or null when the sheet was closed.
Future<DirectorySort?> showPartnersSortSheet(
  BuildContext context, {
  required DirectorySort current,
}) => showModalBottomSheet<DirectorySort>(
  context: context,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            JovxPartnersPageStrings.sortTitle,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final sort in DirectorySort.values)
            ListTile(
              key: ValueKey('partners-sort-${sort.name}'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(sortIcon(sort)),
              title: Text(
                sortLabel(sort),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: sort == current
                  ? const Icon(
                      Icons.check_circle_rounded,
                      color: JovxColors.emerald,
                    )
                  : null,
              onTap: () => Navigator.pop(context, sort),
            ),
        ],
      ),
    ),
  ),
);
