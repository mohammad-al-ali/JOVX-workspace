import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show TileLayer;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_product_strings.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../cart/domain/cart_repository.dart';
import '../../cart/presentation/add_to_cart_button.dart';
import '../../home/domain/home_offer.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/domain/partner_whatsapp.dart';
import '../../partners/presentation/partners_map_controller.dart';
import '../../partners/presentation/widgets/partners_map_sheet.dart';
import '../data/directory_product_place_repository.dart';
import '../domain/product_place_repository.dart';
import 'product_actions.dart';
import 'product_badge.dart';
import 'product_details_controller.dart';
import 'product_gallery.dart';
import 'product_headline.dart';
import 'product_place_card.dart';
import 'product_section_card.dart';

/// «احصل عليه»: everything about one product and where to get it, from top to
/// bottom: the picture, the two buttons, the product and its price, its words,
/// the store's place (owner decision 2026-12-24).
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

  /// Replaces opening a link outside the app (WhatsApp), in tests.
  final Future<bool> Function(Uri uri)? launchUri;

  /// The signed-in account's cart; null (a guest) shows no «أضف للسلة».
  final CartRepository? cart;

  const ProductDetailsScreen({
    super.key,
    required this.offer,
    this.userLatitude,
    this.userLongitude,
    this.onShowStore,
    this.places = const DirectoryProductPlaceRepository(),
    this.mapTiles,
    this.launchUri,
    this.cart,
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

  Future<void> _showOnMap(DirectoryStore store) => showPartnersMap(
    context,
    map: PartnersMapController.fixed([store]),
    title: store.name,
    userLatitude: widget.userLatitude,
    userLongitude: widget.userLongitude,
    tiles: widget.mapTiles,
  );

  /// WhatsApp on the partner's contact phone (the server puts it on the
  /// store), with a message that names the product. Null when the store is not
  /// known or the partner has none: no button.
  Uri? get _whatsappUri => _details.status == ProductPlaceStatus.found
      ? whatsappUri(
          _details.store?.whatsappPhone ?? '',
          productWhatsappMessage(offer.name),
        )
      : null;

  Future<void> _openLink(Uri uri) async {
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
    textDirection: jovxTextDirection,
    child: Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: JovxProductStrings.pageTitle),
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
            if (offer.storeId.isNotEmpty)
              ListenableBuilder(
                listenable: _details,
                builder: (context, _) => _actions(),
              ),
            const SizedBox(height: JovxSpacing.sm),
            ProductSectionCard(children: [ProductHeadline(offer: offer)]),
            if (widget.cart != null && offer.id.isNotEmpty && !offer.outOfStock) ...[
              const SizedBox(height: JovxSpacing.sm),
              AddToCartButton(productId: offer.id, repository: widget.cart!),
            ],
            if (offer.description.isNotEmpty) ...[
              const SizedBox(height: JovxSpacing.sm),
              ProductSectionCard(
                title: JovxProductStrings.about,
                children: [
                  Text(offer.description, style: JovxTypography.body),
                ],
              ),
            ],
            if (offer.storeId.isNotEmpty) ...[
              const SizedBox(height: JovxSpacing.sm),
              ListenableBuilder(
                listenable: _details,
                builder: (context, _) => ProductPlaceCard(
                  key: const Key('product-place-section'),
                  offer: offer,
                  store: _details.store,
                  status: _details.status,
                  onRetry: _details.load,
                  onShowMap: _showOnMap,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  List<Widget> _badges() => [
    if (offer.discountPercent > 0)
      ProductBadge(
        key: const Key('product-discount-badge'),
        label: '${offer.discountPercent}%',
        background: JovxColors.brandGold,
        foreground: JovxColors.onBrandGold,
        ltr: true,
      ),
    if (offer.outOfStock)
      ProductBadge.outOfStock(key: Key('product-out-of-stock-badge')),
  ];

  Widget _actions() {
    final link = _whatsappUri;
    return ProductActions(
      loading: _details.status == ProductPlaceStatus.loading,
      onWhatsapp: link == null ? null : () => _openLink(link),
      onShowStore: widget.onShowStore,
    );
  }
}
