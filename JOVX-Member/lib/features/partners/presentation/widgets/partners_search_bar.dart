import 'package:flutter/material.dart';

import '../../../../core/localization/jovx_partner_search_strings.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../../../core/widgets/jovx_search_row.dart';
import '../../domain/partner_directory.dart';

/// The partners search box with the favourites heart beside it, in the shared
/// [JovxSearchRow] the Store uses too.
class PartnersSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;
  final VoidCallback onClear;

  /// The list is narrowed to the member's favourites.
  final bool favouritesOnly;

  /// Null where the page offers no favourites to open (the legacy list, when
  /// the server has no directory): the heart is then left out, as the Store
  /// does on a partner's own page.
  final VoidCallback? onFavourites;

  const PartnersSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.favouritesOnly,
    required this.onFavourites,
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
      if (onFavourites case final open?)
        JovxSearchAction(
          key: const Key('partners-favourites'),
          icon: favouritesOnly
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          tooltip: JovxPartnersPageStrings.favoritesOnly,
          onTap: open,
          selected: favouritesOnly,
        ),
    ],
  );
}
