import 'package:flutter/material.dart';

import '../../../../core/localization/jovx_partner_search_strings.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../../../core/widgets/jovx_search_row.dart';
import '../../domain/partner_directory.dart';

/// The partners search box with the filter button beside it, in the shared
/// [JovxSearchRow] the Store uses too.
class PartnersSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;
  final VoidCallback onClear;

  /// How many filters of the sheet are on; shown on the button.
  final int filterCount;
  final VoidCallback onFilter;

  const PartnersSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.filterCount,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) => JovxSearchRow(
    fieldKey: const Key('partners-search'),
    controller: controller,
    hintText: JovxPartnerSearchStrings.hint,
    clearTooltip: JovxPartnerSearchStrings.clear,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    onClear: onClear,
    maxLength: PartnerDirectoryRepository.maxQueryLength,
    actions: [
      JovxSearchAction(
        key: const Key('partners-filter'),
        icon: Icons.tune_rounded,
        tooltip: JovxPartnersPageStrings.filter,
        onTap: onFilter,
        selected: filterCount > 0,
        count: filterCount,
      ),
    ],
  );
}
