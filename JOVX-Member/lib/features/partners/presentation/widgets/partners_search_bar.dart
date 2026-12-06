import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_radius.dart';
import '../../../../core/localization/jovx_partner_search_strings.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../domain/partner_directory.dart';

/// The search box with the filter button beside it.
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
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(JovxRadii.md),
      borderSide: const BorderSide(color: JovxColors.lightGray),
    );
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('partners-search'),
            controller: controller,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted(),
            textInputAction: TextInputAction.search,
            maxLength: PartnerDirectoryRepository.maxQueryLength,
            decoration: InputDecoration(
              hintText: JovxPartnerSearchStrings.hint,
              counterText: '',
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: JovxPartnerSearchStrings.clear,
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: JovxColors.white,
              border: border,
              enabledBorder: border,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox.square(
          dimension: 48,
          child: Material(
            color: filterCount > 0 ? JovxColors.evergreen : JovxColors.white,
            borderRadius: BorderRadius.circular(JovxRadii.md),
            child: InkWell(
              key: const Key('partners-filter'),
              onTap: onFilter,
              borderRadius: BorderRadius.circular(JovxRadii.md),
              child: Tooltip(
                message: JovxPartnersPageStrings.filter,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(JovxRadii.md),
                    border: Border.all(
                      color: filterCount > 0
                          ? JovxColors.evergreen
                          : JovxColors.lightGray,
                    ),
                  ),
                  child: Center(
                    child: Badge(
                      isLabelVisible: filterCount > 0,
                      backgroundColor: JovxColors.warmAccent,
                      textColor: JovxColors.evergreen,
                      label: Text('$filterCount'),
                      child: Icon(
                        Icons.tune_rounded,
                        color: filterCount > 0
                            ? JovxColors.white
                            : JovxColors.evergreen,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
