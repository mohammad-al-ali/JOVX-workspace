import 'package:flutter/material.dart';

import '../../../core/design/jovx_button_styles.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partners_page_strings.dart';
import '../../../core/localization/jovx_product_strings.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../home/domain/home_offer.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/domain/partner_experience_utils.dart';
import 'product_details_controller.dart';
import 'product_section_card.dart';

/// «أين تحصل عليه»: the store's name, address and distance, each on a line with
/// its own icon, and the map when the store has coordinates. It has its own
/// loading and failure states.
class ProductPlaceCard extends StatelessWidget {
  final HomeOffer offer;
  final DirectoryStore? store;
  final ProductPlaceStatus status;
  final VoidCallback onRetry;
  final void Function(DirectoryStore store) onShowMap;

  const ProductPlaceCard({
    super.key,
    required this.offer,
    required this.store,
    required this.status,
    required this.onRetry,
    required this.onShowMap,
  });

  @override
  Widget build(BuildContext context) {
    final name = store?.name ?? offer.storeName;
    return ProductSectionCard(
      title: JovxProductStrings.whereToGetIt,
      children: [
        if (name.isNotEmpty)
          _PlaceLine(
            icon: Icons.storefront_outlined,
            children: [Text(name, style: JovxTypography.bodyStrong)],
          ),
        ...switch (status) {
          ProductPlaceStatus.none => const [],
          ProductPlaceStatus.loading => [
            if (offer.cityName.isNotEmpty) _place([_city]),
            const _PlaceLoading(),
          ],
          ProductPlaceStatus.failed => [
            const SizedBox(height: JovxSpacing.xs),
            JovxErrorState(
              key: const Key('product-place-failed'),
              layout: JovxErrorLayout.banner,
              title: JovxProductStrings.placeFailedTitle,
              message: JovxProductStrings.placeFailedMessage,
              onRetry: onRetry,
            ),
          ],
          ProductPlaceStatus.notFound => [
            _place([if (offer.cityName.isNotEmpty) _city, const _NoAddress()]),
          ],
          ProductPlaceStatus.found => _found(store!),
        },
      ],
    );
  }

  List<Widget> _found(DirectoryStore store) {
    final place = store.placeLabel;
    final distance = store.distanceKm;
    return [
      _place([
        if (place.isNotEmpty)
          Text(
            place,
            key: const Key('product-place-address'),
            style: JovxTypography.body,
          )
        else
          const _NoAddress(),
        if (store.addressDetails.isNotEmpty)
          Text(
            store.addressDetails,
            key: const Key('product-place-details'),
            style: JovxTypography.label.copyWith(color: JovxColors.gray),
          ),
      ]),
      // Only what the server said: the phone never works it out.
      if (distance != null)
        _PlaceLine(
          icon: Icons.near_me_outlined,
          children: [
            Text(
              JovxPartnersPageStrings.distanceAway(
                partnerDistanceText(distance),
              ),
              key: const Key('product-place-distance'),
              style: JovxTypography.body,
            ),
          ],
        ),
      if (store.hasLocation) ...[
        const SizedBox(height: JovxSpacing.sm),
        OutlinedButton.icon(
          key: const Key('product-show-on-map'),
          style: JovxButtonStyles.secondary,
          onPressed: () => onShowMap(store),
          icon: const Icon(Icons.map_outlined),
          label: const Text(JovxPartnersPageStrings.showOnMap),
        ),
      ],
    ];
  }

  Widget _place(List<Widget> children) =>
      _PlaceLine(icon: Icons.place_outlined, children: children);

  /// The city the list already gave, while the store itself is not known.
  Widget get _city => Text(offer.cityName, style: JovxTypography.body);
}

/// One line of the card: its icon, then its words. Every line's words start
/// at the same edge.
class _PlaceLine extends StatelessWidget {
  static const iconSize = 20.0;

  final IconData icon;
  final List<Widget> children;

  const _PlaceLine({required this.icon, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: JovxSpacing.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          // Centres the icon on the first line of the words.
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: iconSize, color: JovxColors.brandForest),
        ),
        const SizedBox(width: JovxSpacing.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    ),
  );
}

class _PlaceLoading extends StatelessWidget {
  const _PlaceLoading();

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('product-place-loading'),
    children: [
      const SizedBox(
        width: _PlaceLine.iconSize,
        child: Center(
          child: SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      const SizedBox(width: JovxSpacing.xs),
      Expanded(
        child: Text(
          JovxProductStrings.placeLoading,
          style: JovxTypography.caption,
        ),
      ),
    ],
  );
}

class _NoAddress extends StatelessWidget {
  const _NoAddress() : super(key: const Key('product-place-none'));

  @override
  Widget build(BuildContext context) => Text(
    JovxProductStrings.placeNoAddress,
    style: JovxTypography.label.copyWith(color: JovxColors.gray),
  );
}
