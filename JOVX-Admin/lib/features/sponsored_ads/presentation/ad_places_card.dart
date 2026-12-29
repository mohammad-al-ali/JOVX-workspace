import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/sponsored_ads_admin.dart';
import 'ad_list_strings.dart';

/// Where ads show in the member app: one row per place with its switch. The
/// points place also says who sees it.
class AdPlacesCard extends StatelessWidget {
  const AdPlacesCard({
    super.key,
    required this.places,
    required this.switching,
    required this.onToggle,
    required this.onAudience,
  });

  final List<AdPlaceSwitch> places;

  /// Places whose change the server has not answered yet.
  final Set<AdPlace> switching;
  final void Function(AdPlace place, bool enabled) onToggle;
  final ValueChanged<AdPlaceSwitch> onAudience;

  static IconData iconOf(AdPlace place) => switch (place) {
    AdPlace.homeTop => Icons.home_outlined,
    AdPlace.partnersList => Icons.storefront_outlined,
    AdPlace.storeTop => Icons.shopping_bag_outlined,
    AdPlace.pointsTop => Icons.redeem_outlined,
  };

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AdminSpace.md,
            AdminSpace.sm,
            AdminSpace.md,
            0,
          ),
          child: Text(
            AdListStrings.places,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        // The app's order, so the points audience row closes the list.
        for (final place in [
          ...places,
        ]..sort((a, b) => a.place.index.compareTo(b.place.index))) ...[
          SwitchListTile(
            key: ValueKey('ads-place-${place.place.wire}'),
            dense: true,
            visualDensity: VisualDensity.compact,
            secondary: Icon(iconOf(place.place), color: AdminPalette.forest),
            title: Text(place.place.label),
            subtitle: Text(
              place.enabled
                  ? AdListStrings.running(place.campaignsInForce)
                  : AdListStrings.off,
            ),
            value: place.enabled,
            onChanged: switching.contains(place.place)
                ? null
                : (value) => onToggle(place.place, value),
          ),
          if (place.place == AdPlace.pointsTop)
            ListTile(
              key: const Key('ads-audience'),
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: const Icon(
                Icons.visibility_outlined,
                color: AdminPalette.forest,
              ),
              title: const Text(AdListStrings.seenBy),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    place.audience.label,
                    style: const TextStyle(
                      color: AdminPalette.forest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(Icons.expand_more_rounded),
                ],
              ),
              onTap: switching.contains(place.place)
                  ? null
                  : () => onAudience(place),
            ),
        ],
      ],
    ),
  );
}
