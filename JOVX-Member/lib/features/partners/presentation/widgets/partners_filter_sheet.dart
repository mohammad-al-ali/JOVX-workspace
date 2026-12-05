import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../domain/partner_directory.dart';

/// What the filter sheet sets. The tier and "open now" go to the server;
/// favorites are the member's own and are kept on the phone.
class PartnersFilterChoice {
  final DirectoryTierFilter tier;
  final bool openNow;
  final bool favoritesOnly;

  const PartnersFilterChoice({
    this.tier = DirectoryTierFilter.any,
    this.openNow = false,
    this.favoritesOnly = false,
  });

  /// How many filters are on, for the button's badge. "Featured" is a chip of
  /// the rail, not a filter of the sheet.
  int get count =>
      (tierOfSheet(tier) == DirectoryTierFilter.any ? 0 : 1) +
      (openNow ? 1 : 0) +
      (favoritesOnly ? 1 : 0);

  /// The tiers the sheet offers; "featured" belongs to the rail.
  static DirectoryTierFilter tierOfSheet(DirectoryTierFilter tier) =>
      tier == DirectoryTierFilter.featured ? DirectoryTierFilter.any : tier;
}

String tierFilterLabel(DirectoryTierFilter tier) => switch (tier) {
  DirectoryTierFilter.any => JovxPartnersPageStrings.tierAny,
  DirectoryTierFilter.featured => JovxPartnersPageStrings.featured,
  DirectoryTierFilter.gold => JovxPartnersPageStrings.tierGold,
  DirectoryTierFilter.silver => JovxPartnersPageStrings.tierSilver,
  DirectoryTierFilter.bronze => JovxPartnersPageStrings.tierBronze,
};

/// Opens the sheet on [current]; null when it was closed without applying.
Future<PartnersFilterChoice?> showPartnersFilterSheet(
  BuildContext context, {
  required PartnersFilterChoice current,
  required bool showFavorites,
}) => showModalBottomSheet<PartnersFilterChoice>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _FilterSheet(initial: current, showFavorites: showFavorites),
);

class _FilterSheet extends StatefulWidget {
  final PartnersFilterChoice initial;
  final bool showFavorites;

  const _FilterSheet({required this.initial, required this.showFavorites});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late var tier = PartnersFilterChoice.tierOfSheet(widget.initial.tier);
  late var openNow = widget.initial.openNow;
  late var favoritesOnly = widget.initial.favoritesOnly;

  static const _tiers = [
    DirectoryTierFilter.any,
    DirectoryTierFilter.gold,
    DirectoryTierFilter.silver,
    DirectoryTierFilter.bronze,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              JovxPartnersPageStrings.filterTitle,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            const Text(
              JovxPartnersPageStrings.tierTitle,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in _tiers)
                  ChoiceChip(
                    key: ValueKey('partners-filter-tier-${value.name}'),
                    label: Text(tierFilterLabel(value)),
                    selected: tier == value,
                    selectedColor: JovxColors.mintSoft,
                    onSelected: (_) => setState(() => tier = value),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              key: const Key('partners-filter-open-now'),
              contentPadding: EdgeInsets.zero,
              value: openNow,
              onChanged: (value) => setState(() => openNow = value),
              title: const Text(JovxPartnersPageStrings.openNow),
              secondary: const Icon(Icons.schedule_rounded),
            ),
            if (widget.showFavorites)
              SwitchListTile.adaptive(
                key: const Key('partners-filter-favorites'),
                contentPadding: EdgeInsets.zero,
                value: favoritesOnly,
                onChanged: (value) => setState(() => favoritesOnly = value),
                title: const Text(JovxPartnersPageStrings.favoritesOnly),
                secondary: const Icon(Icons.favorite_border_rounded),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('partners-filter-clear'),
                    onPressed: () =>
                        Navigator.pop(context, const PartnersFilterChoice()),
                    child: const Text(JovxPartnersPageStrings.clearAll),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    key: const Key('partners-filter-apply'),
                    onPressed: () => Navigator.pop(
                      context,
                      PartnersFilterChoice(
                        tier: tier,
                        openNow: openNow,
                        favoritesOnly: favoritesOnly,
                      ),
                    ),
                    child: const Text(JovxPartnersPageStrings.apply),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
