import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show TileLayer;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partners_page_strings.dart';
import '../../../core/localization/jovx_product_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../catalog/data/catalog_repository.dart' show PartnerBranch;
import '../../home/domain/home_offer.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/domain/partner_experience_utils.dart';
import '../../partners/presentation/partners_map_controller.dart';
import '../../partners/presentation/widgets/partners_map_sheet.dart';
import '../../partners/presentation/widgets/show_store_button.dart';
import '../data/directory_product_place_repository.dart';
import '../domain/product_place_repository.dart';
import 'product_details_controller.dart';
import 'product_gallery.dart';
import 'store_widgets.dart' show storeMoney;

/// «احصل عليه»: everything about one product and where to get it.
///
/// The product shows at once from the data of the list it was tapped in; the
/// store's place is read on its own and has its own loading and failure
/// states, so a slow or failed read never hides the product. Open to everyone
/// (guest, member, family member).
class ProductDetailsScreen extends StatefulWidget {
  /// The product as the list gave it.
  final HomeOffer offer;

  /// The member's position when the app knows it. It is only sent to the
  /// server, which answers the distance; the page never computes one.
  final double? userLatitude;
  final double? userLongitude;

  /// Opens the product's store on the partner's page; says whether it did.
  /// Null (the member is already in that store) shows no «عرض المتجر».
  final Future<bool> Function(BuildContext context)? onShowStore;

  /// Reads the store's place; the directory unless a test brings its own.
  final ProductPlaceRepository places;

  /// Replaces the OpenStreetMap tiles of the map, in tests.
  final TileLayer? mapTiles;

  /// Replaces opening a link outside the app (directions), in tests.
  final Future<bool> Function(Uri uri)? launchUri;

  const ProductDetailsScreen({
    super.key,
    required this.offer,
    this.userLatitude,
    this.userLongitude,
    this.onShowStore,
    this.places = const DirectoryProductPlaceRepository(),
    this.mapTiles,
    this.launchUri,
  });

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late final ProductDetailsController _details = ProductDetailsController(
    offer: widget.offer,
    places: widget.places,
    latitude: widget.userLatitude,
    longitude: widget.userLongitude,
  );

  HomeOffer get offer => widget.offer;

  @override
  void initState() {
    super.initState();
    _details.load();
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  PartnerBranch _branchOf(DirectoryStore store) => PartnerBranch(
    id: store.id,
    name: store.name,
    city: store.cityName,
    address: store.addressName,
    latitude: store.hasLocation ? store.latitude : null,
    longitude: store.hasLocation ? store.longitude : null,
  );

  Future<void> _showOnMap(DirectoryStore store) => showPartnersMap(
    context,
    map: PartnersMapController.fixed([store]),
    title: store.name,
    userLatitude: widget.userLatitude,
    userLongitude: widget.userLongitude,
    tiles: widget.mapTiles,
  );

  /// The link carries only the store's place, never the member's position.
  Future<void> _openDirections(DirectoryStore store) async {
    final uri = partnerDirectionsUri(store.name, _branchOf(store));
    var opened = false;
    try {
      opened =
          await (widget.launchUri?.call(uri) ??
              launchUrl(uri, mode: LaunchMode.externalApplication));
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      showJovxSnack(context, JovxProductStrings.launchFailed);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: AppBar(title: const Text(JovxProductStrings.pageTitle)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            JovxSpacing.md,
            JovxSpacing.sm,
            JovxSpacing.md,
            JovxSpacing.lg,
          ),
          children: [
            ProductGallery(pictures: offer.pictures, badges: _badges()),
            const SizedBox(height: JovxSpacing.md),
            ..._info(),
            if (offer.storeId.isNotEmpty) ...[
              const SizedBox(height: JovxSpacing.md),
              ListenableBuilder(
                listenable: _details,
                builder: (context, _) => _placeSection(),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  List<Widget> _badges() => [
    if (offer.discountPercent > 0)
      _Badge(
        key: const Key('product-discount-badge'),
        label: '${offer.discountPercent}%',
        background: JovxColors.brandGold,
        foreground: JovxColors.onBrandGold,
        ltr: true,
      ),
    if (offer.outOfStock)
      const _Badge(
        key: Key('product-out-of-stock-badge'),
        label: JovxProductStrings.outOfStock,
        background: JovxColors.errorSoft,
        foreground: JovxColors.error,
      ),
  ];

  List<Widget> _info() {
    final from = [
      offer.storeName,
      offer.categoryName,
    ].where((part) => part.isNotEmpty).join(' · ');
    return [
      if (from.isNotEmpty) Text(from, style: JovxTypography.caption),
      Text(
        offer.name,
        style: JovxTypography.sectionTitle.copyWith(
          color: JovxColors.brandForest,
        ),
      ),
      const SizedBox(height: JovxSpacing.xs),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: JovxSpacing.sm,
        children: [
          Text(
            storeMoney(offer.memberPrice),
            style: JovxTypography.metric.copyWith(
              color: JovxColors.brandForest,
              fontSize: 24,
            ),
          ),
          if (offer.price > offer.memberPrice)
            Text(
              storeMoney(offer.price),
              style: JovxTypography.label.copyWith(
                color: JovxColors.gray,
                decoration: TextDecoration.lineThrough,
              ),
            ),
        ],
      ),
      if (offer.saving > 0 || offer.points > 0) ...[
        const SizedBox(height: JovxSpacing.xxs),
        Text(
          [
            if (offer.saving > 0)
              JovxProductStrings.youSave(storeMoney(offer.saving)),
            if (offer.points > 0)
              JovxProductStrings.youEarn(
                JovxCurrency.formatNumber(offer.points),
              ),
          ].join(' '),
          style: JovxTypography.label.copyWith(color: JovxColors.brandForest),
        ),
      ],
      if (offer.description.isNotEmpty) ...[
        const SizedBox(height: JovxSpacing.sm),
        Text(offer.description, style: JovxTypography.body),
      ],
    ];
  }

  Widget _placeSection() {
    final store = _details.store;
    final status = _details.status;
    final name = store?.name ?? offer.storeName;
    final distance = store?.distanceKm;
    final place = store?.placeLabel ?? '';
    final canNavigate =
        store != null && (store.hasLocation || place.isNotEmpty);
    return Container(
      key: const Key('product-place-section'),
      padding: const EdgeInsets.all(JovxComponentMetrics.cardPadding),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.place_outlined, color: JovxColors.brandForest),
              const SizedBox(width: JovxSpacing.xs),
              Expanded(
                child: Text(
                  JovxProductStrings.whereToGetIt,
                  style: JovxTypography.h3,
                ),
              ),
            ],
          ),
          const SizedBox(height: JovxSpacing.sm),
          if (name.isNotEmpty) Text(name, style: JovxTypography.bodyStrong),
          switch (status) {
            ProductPlaceStatus.none => const SizedBox.shrink(),
            ProductPlaceStatus.loading => _knownCity(
              extra: const _PlaceLoading(),
            ),
            ProductPlaceStatus.failed => Padding(
              padding: const EdgeInsets.only(top: JovxSpacing.xs),
              child: JovxErrorState(
                key: const Key('product-place-failed'),
                layout: JovxErrorLayout.banner,
                title: JovxProductStrings.placeFailedTitle,
                message: JovxProductStrings.placeFailedMessage,
                onRetry: _details.load,
              ),
            ),
            ProductPlaceStatus.notFound => _knownCity(
              extra: const _Quiet(
                key: Key('product-place-none'),
                JovxProductStrings.placeNoAddress,
              ),
            ),
            ProductPlaceStatus.found => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (place.isNotEmpty)
                  Text(
                    place,
                    key: const Key('product-place-address'),
                    style: JovxTypography.body,
                  )
                else
                  const _Quiet(
                    key: Key('product-place-none'),
                    JovxProductStrings.placeNoAddress,
                  ),
                if (store!.addressDetails.isNotEmpty)
                  Text(
                    store.addressDetails,
                    key: const Key('product-place-details'),
                    style: JovxTypography.label.copyWith(
                      color: JovxColors.gray,
                    ),
                  ),
                // Only what the server said: the phone never works it out.
                if (distance != null)
                  Padding(
                    padding: const EdgeInsets.only(top: JovxSpacing.xxs),
                    child: Text(
                      JovxPartnersPageStrings.distanceAway(
                        partnerDistanceText(distance),
                      ),
                      key: const Key('product-place-distance'),
                      style: JovxTypography.label.copyWith(
                        color: JovxColors.brandForest,
                      ),
                    ),
                  ),
              ],
            ),
          },
          const SizedBox(height: JovxSpacing.sm),
          // The place's actions. The WhatsApp button of a later branch joins
          // them here, after «الاتجاهات», once the server sends the number.
          Wrap(
            spacing: JovxSpacing.xs,
            runSpacing: JovxSpacing.xs,
            children: [
              if (status == ProductPlaceStatus.found && store!.hasLocation)
                OutlinedButton.icon(
                  key: const Key('product-show-on-map'),
                  style: _actionStyle,
                  onPressed: () => _showOnMap(store),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text(JovxPartnersPageStrings.showOnMap),
                ),
              if (status == ProductPlaceStatus.found && canNavigate)
                OutlinedButton.icon(
                  key: const Key('product-directions'),
                  style: _actionStyle,
                  onPressed: () => _openDirections(store),
                  icon: const Icon(Icons.directions_outlined),
                  label: const Text(JovxProductStrings.directions),
                ),
              if (widget.onShowStore != null)
                ShowStoreButton(
                  key: const Key('product-show-store'),
                  open: widget.onShowStore!,
                  style: _actionStyle,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// The city the list already gave, while the store itself is not known.
  Widget _knownCity({required Widget extra}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (offer.cityName.isNotEmpty)
        Text(offer.cityName, style: JovxTypography.body),
      Padding(
        padding: const EdgeInsets.only(top: JovxSpacing.xxs),
        child: extra,
      ),
    ],
  );

  static final _actionStyle = OutlinedButton.styleFrom(
    foregroundColor: JovxColors.brandForest,
    side: const BorderSide(color: JovxColors.brandForest),
    minimumSize: const Size(0, JovxComponentMetrics.touchTarget),
  );
}

class _Badge extends StatelessWidget {
  final String label;
  final Color background, foreground;
  final bool ltr;
  const _Badge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.ltr = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: JovxSpacing.sm,
      vertical: JovxSpacing.xxs,
    ),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(JovxRadii.xs),
    ),
    child: Text(
      label,
      textDirection: ltr ? TextDirection.ltr : null,
      style: JovxTypography.bodyStrong.copyWith(color: foreground),
    ),
  );
}

class _PlaceLoading extends StatelessWidget {
  const _PlaceLoading();

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('product-place-loading'),
    children: [
      const SizedBox.square(
        dimension: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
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

class _Quiet extends StatelessWidget {
  final String text;
  const _Quiet(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Text(text, style: JovxTypography.label.copyWith(color: JovxColors.gray));
}
