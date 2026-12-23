import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import 'package:flutter_map/flutter_map.dart' show TileLayer;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/network/jovx_image_headers.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/localization/jovx_partners_page_strings.dart';
import '../../../core/localization/jovx_whatsapp_strings.dart';
import '../../../core/storage/jovx_disk_image_cache.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../auth/presentation/guest_gate.dart';
import '../../partner_ratings/data/api_partner_ratings_repository.dart';
import '../../partner_ratings/domain/partner_ratings_repository.dart';
import '../../partner_ratings/presentation/partner_ratings_controller.dart';
import '../../partner_ratings/presentation/partner_ratings_section.dart';
import '../../store/data/store_products_repository.dart';
import '../../store/presentation/store_products_controller.dart';
import '../data/partner_directory_repository.dart';
import '../data/partner_products_source.dart';
import '../domain/partner_directory.dart';
import '../domain/partner_experience_utils.dart';
import '../domain/partner_whatsapp.dart';
import 'partner_cover_template.dart';
import 'partner_favourites_controller.dart';
import 'partners_map_controller.dart';
import 'widgets/partners_map_sheet.dart';
import 'jovx_partner_card.dart';
import 'partner_offer_card.dart';
import 'partner_products_section.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_snack.dart';

/// The tab a partner's page opens on.
enum PartnerPageTab {
  /// «نظرة عامة»: the page's own start.
  overview,

  /// «المتجر»: the partner's products. The tab exists only once the partner is
  /// known to have products, so the page opens on the overview until then and
  /// stays there when there are none.
  store,
}

/// Who is looking at the page. The member sees it all; the partner looking at its own page does
/// not see what is meant for members (the heart, the rate button, the wording that addresses a
/// member); [memberPreview] is the member's page shown to the partner, with its buttons inert.
enum PartnerPageViewer { member, owner, memberPreview }

class PartnerDetailsScreen extends StatefulWidget {
  final JovxController controller;
  final PartnerSummary partner;
  final double? userLatitude;
  final double? userLongitude;

  /// The partner's id on the Spring API, when the caller knows it (the
  /// directory and the featured strip do). Without it the ratings are not shown.
  final String? springPartnerId;

  /// The partner's tier, when the caller knows it (the directory and the
  /// featured strip do): gold, silver and bronze frame the header picture.
  final PartnerTier? tier;

  /// Replaces the API-backed ratings repository in tests.
  final PartnerRatingsRepository? ratingsRepository;

  /// The partner's stores on the Spring API, when the caller knows them (the
  /// partners page and its map do). They are where the page reads the
  /// partner's places from: address, coordinates and the server's distance.
  /// Null (a notification, an ad, Home) makes the page look them up in the
  /// directory (one read, with the member's position when known, which also
  /// feeds the products); until that answers, and when it finds none, the page
  /// shows the old catalog's branches and the phone's distance as before.
  /// Home's featured strip does not pass stores: its card knows one store of
  /// the partner, without its address or pin (its distance, to the nearest of
  /// the partner's stores, is only for the card's capsule).
  final List<DirectoryStore>? springStores;

  /// Replaces the API-backed products of the partner in tests.
  final StoreProductsSource? productsSource;

  /// Replaces the API-backed directory the stores are looked up in, in tests.
  final PartnerDirectoryRepository? directory;

  /// Replaces the OpenStreetMap tiles of the partner's map, in tests.
  final TileLayer? mapTiles;

  /// Replaces opening a link outside the app (directions, call), in tests.
  final Future<bool> Function(Uri uri)? launchUri;

  /// The tab to open on. [PartnerPageTab.store] is taken once, as soon as the
  /// partner's products are known to exist; whatever tab the member picks
  /// afterwards stays.
  final PartnerPageTab initialTab;

  /// True when the page sits inside another screen that already has the bar (the partner's
  /// «متجري» preview of its own page): the page is then drawn without its own bar.
  final bool embedded;

  /// Who is looking; see [PartnerPageViewer].
  final PartnerPageViewer viewer;

  const PartnerDetailsScreen({
    super.key,
    required this.controller,
    required this.partner,
    this.userLatitude,
    this.userLongitude,
    this.springPartnerId,
    this.tier,
    this.ratingsRepository,
    this.springStores,
    this.productsSource,
    this.directory,
    this.mapTiles,
    this.launchUri,
    this.initialTab = PartnerPageTab.overview,
    this.embedded = false,
    this.viewer = PartnerPageViewer.member,
  });

  @override
  State<PartnerDetailsScreen> createState() => _PartnerDetailsScreenState();
}

class _PartnerDetailsScreenState extends State<PartnerDetailsScreen> {
  static final Map<String, Color> _partnerAccentCache = <String, Color>{};

  /// How close to the end of the products the next page is asked for.
  static const _loadAheadPixels = 700.0;

  final ScrollController _scroll = ScrollController();
  Color? _partnerAccent;
  int _selectedTab = 0;

  /// The requested [PartnerDetailsScreen.initialTab] has not been applied yet:
  /// it waits for the products, and is applied only once.
  late bool _initialTabPending = widget.initialTab == PartnerPageTab.store;

  /// The stores the page found itself when it was opened without them; null
  /// until the lookup answers, and when it finds none.
  List<DirectoryStore>? _lookedUpStores;

  /// The page was given its stores, or its own lookup has answered (with
  /// stores, none, or a failure). Until then the page does not know whether
  /// Spring stores will replace the old catalog's places and WhatsApp number.
  late bool _storesKnown = widget.springStores != null;

  /// The partner's products from the server; null until its stores are known.
  StoreProductsController? _products;

  /// The products tab stays once the partner showed products, whatever the
  /// member searches for afterwards.
  bool _hasProducts = false;

  /// The server answered and the partner has no product shown to members.
  bool _noProducts = false;

  /// How many products the partner has, before any search or filter.
  int? _productCount;

  /// Kept here so the ratings survive scrolling and tab changes.
  PartnerRatingsController? _ratings;

  JovxController get controller => widget.controller;
  bool get _isOwner => widget.viewer == PartnerPageViewer.owner;
  bool get _isPreview => widget.viewer == PartnerPageViewer.memberPreview;

  void _previewOnly() => showJovxSnack(context, JovxPartnersPageStrings.previewOnly);

  Future<void> _toggleFavourite(BuildContext context) async {
    if (_isPreview) return _previewOnly();
    if (!favourites.signedIn) {
      unawaited(showGuestGateSheet(context, controller: controller));
      return;
    }
    final outcome = await favourites.toggle(widget.springPartnerId!);
    final error = outcome.error;
    if (error != null && context.mounted) showJovxSnack(context, error);
  }
  PartnerFavouritesController get favourites => controller.partnerFavourites;
  PartnerSummary get partner => widget.partner;
  double? get userLatitude => widget.userLatitude;
  double? get userLongitude => widget.userLongitude;

  Color get _accentColor => _partnerAccent ?? JovxColors.emerald;

  Color get _accentDeep {
    if (_partnerAccent == null) return JovxColors.evergreen;
    final hsl = HSLColor.fromColor(_accentColor);
    return hsl.withLightness(math.min(hsl.lightness, .30)).toColor();
  }

  Color get _accentSoft => _partnerAccent == null
      ? JovxColors.mintSoft
      : Color.lerp(JovxColors.softWhite, _accentColor, .12)!;

  Color get _accentLine => _partnerAccent == null
      ? JovxColors.lightGray
      : Color.lerp(JovxColors.lightGray, _accentColor, .18)!;

  Color get _pageTopTint => _partnerAccent == null
      ? JovxColors.softWhite
      : Color.lerp(JovxColors.softWhite, _accentColor, .085)!;

  Color get _pageMidTint => _partnerAccent == null
      ? JovxColors.softWhite
      : Color.lerp(JovxColors.softWhite, _accentColor, .025)!;

  @override
  void initState() {
    super.initState();
    final springPartnerId = widget.springPartnerId;
    if (springPartnerId != null && springPartnerId.isNotEmpty) {
      _ratings = PartnerRatingsController(
        repository: widget.ratingsRepository ?? ApiPartnerRatingsRepository(),
        partnerId: springPartnerId,
      )..load(withMine: controller.loggedIn);
    }
    unawaited(_loadPartnerAccent());
    _scheduleInitialData();
    _scroll.addListener(_loadMoreProductsNearTheEnd);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_openProducts());
    });
  }

  /// Reads the first page of the partner's products; the products tab shows
  /// once there is one.
  Future<void> _openProducts() async {
    var source = widget.productsSource;
    var stores = widget.springStores;
    if (stores == null) {
      // A page opened without the stores (a notification, an ad, Home): one
      // read of the directory gives the stores for the places and the
      // products alike, with the member's position when the app knows it so
      // the server's distance comes with them.
      final found = stores = await partnerStores(
        partner,
        widget.directory ?? const SpringPartnerDirectoryRepository(),
        latitude: userLatitude ?? controller.userLatitude,
        longitude: userLongitude ?? controller.userLongitude,
      );
      if (!mounted) return;
      // Nothing found, or the read failed: the page stays as it was, with the
      // old catalog's branches.
      setState(() {
        _storesKnown = true;
        if (found.isNotEmpty) _lookedUpStores = found;
      });
    }
    if (source == null) {
      if (stores.isEmpty) return;
      source = PartnerProductsSource.of([for (final s in stores) s.id]);
    }
    // A partner's own products keep the server's recommended order: the
    // random order is the Store's «الكل» tab only.
    final products =
        StoreProductsController(source: source, randomOpening: false)
          ..addListener(_productsChanged);
    _products = products;
    await products.open();
  }

  void _productsChanged() {
    final products = _products;
    if (products == null || !mounted) return;
    setState(() {
      if (products.products.isNotEmpty) {
        _hasProducts = true;
        _noProducts = false;
        if (_initialTabPending) {
          _initialTabPending = false;
          _selectedTab = 1;
        }
      } else if (products.failed) {
        // The tab shows its retry instead of the partner looking as if it sold nothing.
        _noProducts = false;
      } else if (!products.loading && !products.query.narrowed) {
        // The server answered: the partner has no product.
        _noProducts = !_hasProducts;
      }
      if (!products.query.narrowed && products.total != null) {
        _productCount = products.total;
      }
    });
  }

  /// Asks for the next page once the member is near the end of the products.
  /// A page that failed waits for the member's retry instead.
  void _loadMoreProductsNearTheEnd() {
    final products = _products;
    if (products == null ||
        _selectedTab != 1 ||
        !_scroll.hasClients ||
        !products.hasMore ||
        products.loading ||
        products.failed) {
      return;
    }
    if (_scroll.position.extentAfter < _loadAheadPixels) {
      unawaited(products.loadMore());
    }
  }

  void _scheduleInitialData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (controller.loggedIn) unawaited(favourites.load());
    });
  }

  @override
  void didUpdateWidget(covariant PartnerDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) _scheduleInitialData();
    if (oldWidget.partner.imageUrl.trim() != partner.imageUrl.trim() ||
        oldWidget.partner.name.trim() != partner.name.trim()) {
      _partnerAccent = null;
      unawaited(_loadPartnerAccent());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _products
      ?..removeListener(_productsChanged)
      ..dispose();
    _ratings?.dispose();
    super.dispose();
  }

  Future<void> _loadPartnerAccent() async {
    final partnerName = partner.name.trim();
    final templateAccent = PartnerCoverTemplate.accentFor(partnerName);
    if (templateAccent != null) {
      _partnerAccent = templateAccent;
      return;
    }
    final imageUrl = partner.imageUrl.trim();
    if (imageUrl.isEmpty) return;

    final cached = _partnerAccentCache[imageUrl];
    if (cached != null) {
      if (partner.imageUrl.trim() == imageUrl) {
        _partnerAccent = cached;
      }
      return;
    }

    final cachedFile = await JovxDiskImageCache.ensure(
      imageUrl,
      headers: jovxImageHeaders(imageUrl),
      networkWidth: 160,
    );
    if (cachedFile == null) return;

    final provider = ResizeImage(
      FileImage(cachedFile),
      width: 96,
    );
    final stream = provider.resolve(const ImageConfiguration());
    final imageCompleter = Completer<ui.Image>();
    late final ImageStreamListener listener;

    listener = ImageStreamListener(
      (info, _) {
        if (!imageCompleter.isCompleted) {
          imageCompleter.complete(info.image);
        }
      },
      onError: (Object error, StackTrace? stackTrace) {
        if (!imageCompleter.isCompleted) {
          imageCompleter.completeError(error, stackTrace);
        }
      },
    );

    stream.addListener(listener);
    try {
      final image = await imageCompleter.future.timeout(
        const Duration(seconds: 5),
      );
      final accent = await _extractAccentFromImage(image);
      if (accent == null) return;

      _partnerAccentCache[imageUrl] = accent;
      if (mounted &&
          partner.imageUrl.trim() == imageUrl &&
          partner.name.trim() == partnerName) {
        setState(() => _partnerAccent = accent);
      }
    } catch (_) {
      // Keep the standard JOVX palette when image decoding/color extraction fails.
    } finally {
      stream.removeListener(listener);
    }
  }

  Future<Color?> _extractAccentFromImage(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null || image.width <= 0 || image.height <= 0) return null;

    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    const binCount = 18;
    final weights = List<double>.filled(binCount, 0);
    final red = List<double>.filled(binCount, 0);
    final green = List<double>.filled(binCount, 0);
    final blue = List<double>.filled(binCount, 0);

    final pixelCount = image.width * image.height;
    final step = math.max(1, math.sqrt(pixelCount / 4200).floor());

    for (var y = 0; y < image.height; y += step) {
      for (var x = 0; x < image.width; x += step) {
        final offset = (y * image.width + x) * 4;
        if (offset + 3 >= bytes.length) continue;

        final r = bytes[offset];
        final g = bytes[offset + 1];
        final b = bytes[offset + 2];
        final a = bytes[offset + 3];
        if (a < 160) continue;

        final maxChannel = math.max(r, math.max(g, b));
        final minChannel = math.min(r, math.min(g, b));
        if (maxChannel < 34 || minChannel > 242 || maxChannel - minChannel < 16) {
          continue;
        }

        final color = Color.fromARGB(255, r, g, b);
        final hsl = HSLColor.fromColor(color);
        if (hsl.saturation < .16 || hsl.lightness < .12 || hsl.lightness > .88) {
          continue;
        }

        var bin = (hsl.hue / (360 / binCount)).floor();
        if (bin >= binCount) bin = binCount - 1;

        var lightnessWeight = 1.0 - (hsl.lightness - .50).abs() * 1.15;
        if (lightnessWeight < .35) lightnessWeight = .35;
        final weight = (.45 + hsl.saturation * 1.55) * lightnessWeight;

        weights[bin] += weight;
        red[bin] += r * weight;
        green[bin] += g * weight;
        blue[bin] += b * weight;
      }
    }

    var bestBin = -1;
    var bestWeight = 0.0;
    for (var i = 0; i < binCount; i++) {
      if (weights[i] > bestWeight) {
        bestWeight = weights[i];
        bestBin = i;
      }
    }
    if (bestBin < 0 || bestWeight <= 0) return null;

    final source = Color.fromARGB(
      255,
      (red[bestBin] / bestWeight).round().clamp(0, 255).toInt(),
      (green[bestBin] / bestWeight).round().clamp(0, 255).toInt(),
      (blue[bestBin] / bestWeight).round().clamp(0, 255).toInt(),
    );
    final hsl = HSLColor.fromColor(source);
    var saturation = hsl.saturation;
    if (saturation < .40) saturation = .40;
    if (saturation > .72) saturation = .72;
    var lightness = hsl.lightness;
    if (lightness < .34) lightness = .34;
    if (lightness > .46) lightness = .46;

    return hsl
        .withSaturation(saturation)
        .withLightness(lightness)
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, favourites]),
      builder: (context, _) {
        // The heart belongs to the Spring partner: a page opened without its
        // id (a notification, an ad) has none.
        final springId = widget.springPartnerId;
        final favorite = _isOwner || springId == null || springId.isEmpty
            ? null
            : _isPreview
                ? false
                : favourites.isFavourite(springId);
        final hasOfferValue = partner.benefitDescription.trim().isNotEmpty ||
            partner.offers.isNotEmpty ||
            partner.defaultDiscount > 0 ||
            partner.discount > 0;
        final visibleBranches = _visibleBranches;
        final store = _products;
        // «المتجر» is always there once the partner's stores are known; with no product shown to
        // members it says so instead of hiding.
        final hasStore = store != null;
        if (hasStore && _selectedTab == 1) {
          // A page shorter than the screen leaves nothing to scroll: ask on.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _loadMoreProductsNearTheEnd();
          });
        }

        return Scaffold(
          backgroundColor: JovxColors.softWhite,
          // The member bar: back, the partner's name and the two icons, in
          // the colour the page's tint starts with.
          appBar: widget.embedded
              ? null
              : JovxMemberBar(
                  title: partner.name,
                  backgroundColor: _pageTopTint,
                ),
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, .34, .72],
                colors: [
                  _pageTopTint,
                  _pageMidTint,
                  JovxColors.softWhite,
                ],
              ),
            ),
            child: SafeArea(
              top: false,
              bottom: false,
              child: CustomScrollView(
                controller: _scroll,
                slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverToBoxAdapter(child: _hero(context, favorite)),
                ),
                // Call, WhatsApp and directions sit right under the partner,
                // where "use my card" was; the card is the bottom bar's button.
                if (_hasPrimaryReachActions)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    sliver: SliverToBoxAdapter(child: _reachRow(context)),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: _partnerTabs(
                      context,
                      hasStore: hasStore,
                      productCount: _productCount,
                    ),
                  ),
                ),
                if (_selectedTab == 0 || store == null || !hasStore)
                  ..._overviewSlivers(
                    context,
                    hasOfferValue: hasOfferValue,
                    visibleBranches: visibleBranches,
                  )
                else if (_noProducts)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: JovxEmptyState(
                        key: Key(_isOwner ? 'partner-owner-no-products' : 'partner-no-products'),
                        icon: Icons.inventory_2_outlined,
                        title: _isOwner
                            ? JovxPartnersPageStrings.ownerNoProductsTitle
                            : JovxPartnersPageStrings.noProductsTitle,
                        subtitle: _isOwner
                            ? JovxPartnersPageStrings.ownerNoProductsSubtitle
                            : JovxPartnersPageStrings.noProductsSubtitle,
                      ),
                    ),
                  )
                else
                  PartnerProductsSection(
                    store: store,
                    controller: controller,
                    partnerName: partner.name,
                    accent: _accentColor,
                    accentSoft: _accentSoft,
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 34)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _partnerTabs(
    BuildContext context, {
    required bool hasStore,
    required int? productCount,
  }) {
    Widget tab({
      required int index,
      required IconData icon,
      required String label,
      int? count,
    }) {
      final selected = _selectedTab == index;
      return Expanded(
        child: InkWell(
          onTap: () {
            if (_selectedTab == index) return;
            setState(() => _selectedTab = index);
          },
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: selected ? _accentDeep : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              boxShadow: selected ? JovxShadows.softLift : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : JovxColors.gray,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : JovxColors.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    constraints: const BoxConstraints(minWidth: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: selected
                          ? JovxColors.mint
                          : _accentSoft,
                      borderRadius: BorderRadius.circular(JovxRadii.pill),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: selected ? _accentDeep : _accentColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(JovxSpacing.xxs),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _accentLine),
      ),
      child: Row(
        children: [
          tab(
            index: 0,
            icon: Icons.info_outline_rounded,
            label: 'نظرة عامة',
          ),
          if (hasStore) ...[
            const SizedBox(width: 4),
            tab(
              index: 1,
              icon: Icons.shopping_bag_outlined,
              label: 'المتجر',
              count: productCount,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _overviewSlivers(
    BuildContext context, {
    required bool hasOfferValue,
    required List<PartnerBranch> visibleBranches,
  }) {
    final children = <Widget>[];

    if (hasOfferValue) {
      children.addAll([
        const SizedBox(height: 14),
        _sectionTitle(
          context,
          _isOwner ? 'خصم الأعضاء عندك' : 'خصمك هنا',
          Icons.local_offer_outlined,
        ),
        const SizedBox(height: 8),
        ..._offerCards(),
      ]);
    }
    if (partnerHasMeaningfulAbout(partner)) {
      children.addAll([
        const SizedBox(height: 14),
        _sectionTitle(context, 'لمحة سريعة', Icons.storefront_outlined),
        const SizedBox(height: 8),
        _description(context),
      ]);
    }
    if (visibleBranches.isNotEmpty) {
      children.addAll([
        const SizedBox(height: 14),
        _sectionTitle(
          context,
          visibleBranches.length == 1 ? 'الموقع' : 'الموقع والفروع',
          Icons.location_on_outlined,
          trailing: _canShowOnMap
              ? TextButton.icon(
                  key: const Key('partner-show-on-map'),
                  onPressed: _showOnMap,
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text(JovxPartnersPageStrings.showOnMap),
                )
              : null,
        ),
        const SizedBox(height: 8),
        ...visibleBranches.map((branch) => _branchCard(context, branch)),
      ]);
    }
    if (_hasReliableOpeningHours) {
      children.addAll([
        const SizedBox(height: 14),
        _sectionTitle(context, 'ساعات العمل', Icons.schedule_outlined),
        const SizedBox(height: 8),
        _openingHours(context),
      ]);
    }
    if (_hasSecondaryLinks) {
      children.addAll([
        const SizedBox(height: 14),
        _sectionTitle(context, 'روابط الشريك', Icons.link_rounded),
        const SizedBox(height: 6),
        _secondaryLinks(context),
      ]);
    }
    final ratings = _ratings;
    if (ratings != null) {
      children.addAll([
        const SizedBox(height: 18),
        PartnerRatingsSection(
          partnerId: ratings.partnerId,
          controller: ratings,
          signedIn: _isPreview ? false : controller.loggedIn,
          canRate: !_isOwner,
          onSignedOutTap: _isPreview
              ? _previewOnly
              : () => unawaited(
                  showGuestGateSheet(context, controller: controller),
                ),
        ),
      ]);
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList(delegate: SliverChildListDelegate(children)),
      ),
    ];
  }

  /// [favorite] is null when the page has no Spring partner id: no heart.
  Widget _hero(
    BuildContext context,
    bool? favorite,
  ) {
    final distance = _partnerDistanceKm();
    final openStatus = _trustedOpenStatus();
    final subtitle = partnerProfileSubtitle(partner);
    final fallbackLocation = _visibleBranches.isEmpty
        ? ''
        : _visibleBranches.first.locationLabel.trim();
    final location = partner.location.trim().isNotEmpty
        ? partner.location.trim()
        : fallbackLocation;
    if (widget.tier != null) {
      return _tierHero(context, favorite, subtitle: subtitle, location: location);
    }
    final titleStyle = Theme.of(context)
        .textTheme
        .titleLarge
        ?.copyWith(
          color: JovxColors.evergreen,
          fontWeight: FontWeight.w700,
          height: 1.16,
        );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 144,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (partner.imageUrl.trim().isNotEmpty)
                  JovxCachedNetworkImage(
                    url: partner.imageUrl,
                    headers: jovxImageHeaders(partner.imageUrl),
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.medium,
                    cacheWidth: 760,
                    networkWidth: 900,
                    placeholderBuilder: _imageFallback,
                    errorBuilder: _imageFallback,
                  )
                else
                  _imageFallback(),
                  const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0, .60, 1],
                      colors: [
                        Color(0x160D1B16),
                        Colors.transparent,
                        Color(0x960D1B16),
                      ],
                    ),
                  ),
                ),
                if (favorite != null)
                  PositionedDirectional(
                    end: 10,
                    top: 10,
                    child: _HeroActionButton(
                      tooltip: favorite
                          ? JovxPartnersPageStrings.removeFavorite
                          : JovxPartnersPageStrings.coverAddFavorite,
                      icon: favorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      active: favorite,
                      onTap: () => unawaited(_toggleFavourite(context)),
                    ),
                  ),
                if (partner.discount > 0)
                  PositionedDirectional(
                    start: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: PartnerCoverTemplate.discountBackground(partner.name),
                        borderRadius: BorderRadius.circular(JovxRadii.pill),
                        boxShadow: JovxShadows.softLift,
                      ),
                      child: Text(
                        '${_discount(partner.discount)}%',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          color: PartnerCoverTemplate.discountForeground(partner.name),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                if (openStatus != null || distance != null)
                  PositionedDirectional(
                    end: 10,
                    bottom: 10,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 230),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 5,
                        runSpacing: 5,
                        children: [
                          if (openStatus != null)
                            _detailStatusChip(openStatus),
                          if (distance != null)
                            _PremiumDetailTag(
                              icon: Icons.near_me_outlined,
                              text: _distanceLabel(distance),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: partner.name),
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(start: 5),
                          child: Icon(
                            Icons.verified_rounded,
                            color: JovxColors.emerald,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
                if (subtitle.isNotEmpty || location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (subtitle.isNotEmpty) subtitle,
                      if (location.isNotEmpty && location != subtitle) location,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: JovxColors.gray,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      height: 1.32,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A gold, silver or bronze partner's head: the tier card (owner's design, 2026-12-15) at the
  /// page's width, then the open/closed chip.
  Widget _tierHero(
    BuildContext context,
    bool? favorite, {
    required String subtitle,
    required String location,
  }) {
    final distance = _partnerDistanceKm();
    final openStatus = _trustedOpenStatus();
    final line = [
      if (subtitle.isNotEmpty) subtitle,
      if (location.isNotEmpty && location != subtitle) location,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: JovxPartnerCard(
              key: const Key('partner-tier-hero'),
              partner: partner,
              tier: widget.tier,
              discountPercent: partner.discount,
              subtitle: line,
              distanceKm: distance,
              favorite: favorite,
              onFavoriteTap: () => unawaited(_toggleFavourite(context)),
              onTap: () {},
            ),
          ),
        ),
        if (openStatus != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Align(alignment: AlignmentDirectional.centerStart, child: _detailStatusChip(openStatus)),
          ),
      ],
    );
  }

  Widget _detailStatusChip(
    PartnerOpenStatus status,
  ) {
    final color = status.open == true
        ? JovxColors.success
        : status.open == false
            ? JovxColors.error
            : JovxColors.gray;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white
            .withValues(alpha: .92),
        borderRadius:
            BorderRadius.circular(JovxRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status.open == true
                ? Icons.check_circle_outline
                : status.open == false
                    ? Icons.cancel_outlined
                    : Icons.schedule_outlined,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  /// How far the partner is: the server's distance to the nearest of its
  /// stores when the page has the partner's Spring stores (null when the
  /// server had no location to measure from), the phone's own measure to the
  /// old catalog's branches only for a page without Spring stores.
  double? _partnerDistanceKm() {
    if (_springStores.isNotEmpty) {
      final meters = [
        for (final store in _springStores) ?store.distanceMeters,
      ];
      return meters.isEmpty
          ? null
          : meters.reduce((a, b) => a < b ? a : b) / 1000;
    }
    final lat = userLatitude ??
        controller.userLatitude;
    final lng = userLongitude ??
        controller.userLongitude;

    if (lat == null || lng == null) return null;

    double? best;

    for (final branch in partner.branches) {
      if (branch.latitude == null ||
          branch.longitude == null) {
        continue;
      }

      final distance = _distanceBetweenKm(
        lat,
        lng,
        branch.latitude!,
        branch.longitude!,
      );

      if (best == null || distance < best) {
        best = distance;
      }
    }

    return best;
  }

  PartnerOpenStatus? _trustedOpenStatus() {
    final todayKey = _dayKey(DateTime.now().weekday);
    final raw = partner.openingHours[todayKey];
    if (!_hoursRowIsReliable(raw)) return null;
    final status = partnerOpenStatus(partner);
    return status.open == null ? null : status;
  }

  bool get _hasReliableOpeningHours => _orderedDays.any(
        (key) => _hoursRowIsReliable(partner.openingHours[key]),
      );

  Widget _imageFallback() {
    final icon = switch (partner.category.trim()) {
      'الطعام' => Icons.restaurant_rounded,
      'الهواتف' => Icons.smartphone_rounded,
      'الصحة' => Icons.health_and_safety_rounded,
      'الجمال' => Icons.spa_rounded,
      'التعليم' => Icons.school_rounded,
      'الترفيه' => Icons.sports_esports_rounded,
      'التسوق' => Icons.shopping_bag_rounded,
      'الخدمات' => Icons.handyman_rounded,
      _ => Icons.storefront_rounded,
    };

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [JovxColors.mintSoft, JovxColors.lightGray],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -28,
            bottom: -34,
            child: Icon(
              icon,
              size: 150,
              color: JovxColors.evergreen.withValues(alpha: .045),
            ),
          ),
          Center(
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: JovxColors.evergreen,
                borderRadius: BorderRadius.circular(JovxRadii.md),
                boxShadow: JovxShadows.softLift,
              ),
              child: Icon(
                icon,
                color: JovxColors.warmAccent,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _description(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Text(
        partner.description.trim(),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              height: 1.65,
              color: JovxColors.ink,
            ),
      ),
    );
  }

  /// The partner's Spring stores: the ones the page was given, else the ones
  /// its lookup found, else none (the old catalog's branches then stand).
  List<DirectoryStore> get _springStores =>
      widget.springStores ?? _lookedUpStores ?? const <DirectoryStore>[];

  /// A Spring store as the page's place row.
  static PartnerBranch _branchOfStore(DirectoryStore store) => PartnerBranch(
    id: store.id,
    name: store.name,
    city: store.cityName,
    address: store.addressName,
    latitude: store.hasLocation ? store.latitude : null,
    longitude: store.hasLocation ? store.longitude : null,
  );

  /// The partner's places: its Spring stores when the page has them, else the
  /// old catalog's branches.
  List<PartnerBranch> get _placeBranches => _springStores.isNotEmpty
      ? [for (final store in _springStores) _branchOfStore(store)]
      : partner.branches;

  List<PartnerBranch> get _visibleBranches =>
      _placeBranches.where(_branchHasDisplayValue).toList();

  /// The store directions go to: the nearest by the server's distance, or the
  /// first when there is no distance; only stores with coordinates count.
  DirectoryStore? _directionsStore() {
    DirectoryStore? best;
    for (final store in _springStores) {
      if (!store.hasLocation) continue;
      final nearer =
          best == null ||
          (store.distanceMeters != null &&
              (best.distanceMeters == null ||
                  store.distanceMeters! < best.distanceMeters!));
      if (nearer) best = store;
    }
    return best;
  }

  bool get _canShowOnMap => _springStores.any((store) => store.hasLocation);

  Future<void> _showOnMap() => showPartnersMap(
    context,
    map: PartnersMapController.fixed([
      for (final store in _springStores)
        if (store.hasLocation) store,
    ]),
    title: partner.name,
    userLatitude: userLatitude ?? controller.userLatitude,
    userLongitude: userLongitude ?? controller.userLongitude,
    tiles: widget.mapTiles,
  );

  bool _branchHasDisplayValue(PartnerBranch branch) {
    final hasCoordinates =
        branch.latitude != null && branch.longitude != null;
    return branch.name.trim().isNotEmpty ||
        branch.city.trim().isNotEmpty ||
        branch.address.trim().isNotEmpty ||
        hasCoordinates;
  }

  bool get _hasSecondaryLinks =>
      partner.instagramUrl.trim().isNotEmpty ||
      partner.facebookUrl.trim().isNotEmpty ||
      partner.websiteUrl.trim().isNotEmpty;

  bool get _hasPrimaryReachActions =>
      partner.phone.trim().isNotEmpty ||
      _whatsappUri() != null ||
      _preferredBranch() != null;

  /// The WhatsApp link of the page, or null for no button.
  ///
  /// With Spring stores the page reads only the partner's contact phone,
  /// which the server puts on each of its stores (`whatsappPhone`); no store
  /// carries one, no button, whatever the old catalog says. While its own lookup
  /// is still on its way the page does not know yet whether Spring stores
  /// will answer, so it shows no button rather than an old number that might
  /// go. A page that ended up with no Spring stores keeps the old catalog's
  /// `whatsapp` until the catalog is migrated.
  Uri? _whatsappUri() {
    final message = partnerWhatsappMessage(signedIn: controller.loggedIn);
    if (_springStores.isNotEmpty) {
      final phone = partnerWhatsappPhone(_springStores);
      return phone == null ? null : whatsappUri(phone, message);
    }
    if (!_storesKnown) return null;
    return whatsappUri(partner.whatsapp, message);
  }

  Widget _reachRow(BuildContext context) {
    final actions = <Widget>[];
    final directionsBranch = _preferredBranch();

    if (partner.phone.trim().isNotEmpty) {
      actions.add(
        Expanded(
          child: _BottomReachAction(
            icon: Icons.call_outlined,
            label: 'اتصال',
            emphasized: actions.isEmpty,
            onTap: () => _launch(
              context,
              Uri(
                scheme: 'tel',
                path: partner.phone.trim(),
              ),
            ),
          ),
        ),
      );
    }

    final whatsapp = _whatsappUri();
    if (whatsapp != null) {
      actions.add(
        Expanded(
          child: _BottomReachAction(
            icon: Icons.chat_outlined,
            label: JovxWhatsappStrings.button,
            emphasized: actions.isEmpty,
            onTap: () => _launch(context, whatsapp),
          ),
        ),
      );
    }

    if (directionsBranch != null) {
      actions.add(
        Expanded(
          child: _BottomReachAction(
            icon: Icons.directions_outlined,
            label: 'الاتجاهات',
            emphasized: actions.isEmpty,
            onTap: () => _openDirections(context, directionsBranch),
          ),
        ),
      );
    }

    return Row(
      key: const Key('partner-reach-row'),
      children: [
        for (var index = 0; index < actions.length; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          actions[index],
        ],
      ],
    );
  }

  Widget _secondaryLinks(BuildContext context) {
    final links = <Widget>[];

    if (partner.instagramUrl.trim().isNotEmpty) {
      links.add(
        _SecondaryLinkButton(
          icon: Icons.camera_alt_outlined,
          label: 'إنستغرام',
          onTap: () => _launchWeb(context, partner.instagramUrl),
        ),
      );
    }

    if (partner.facebookUrl.trim().isNotEmpty) {
      links.add(
        _SecondaryLinkButton(
          icon: Icons.public_outlined,
          label: 'فيسبوك',
          onTap: () => _launchWeb(context, partner.facebookUrl),
        ),
      );
    }

    if (partner.websiteUrl.trim().isNotEmpty) {
      links.add(
        _SecondaryLinkButton(
          icon: Icons.language_outlined,
          label: 'الموقع الإلكتروني',
          onTap: () => _launchWeb(context, partner.websiteUrl),
        ),
      );
    }

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: links,
      ),
    );
  }

  PartnerBranch? _preferredBranch() {
    // The server's coordinates first; the old catalog's branch only when no
    // Spring store of the partner has any.
    final store = _directionsStore();
    if (store != null) return _branchOfStore(store);
    final navigable = partner.branches.where(_branchCanNavigate).toList();
    if (navigable.isEmpty) return null;

    final lat = userLatitude ?? controller.userLatitude;
    final lng = userLongitude ?? controller.userLongitude;
    if (lat == null || lng == null) return navigable.first;

    PartnerBranch? best;
    double? bestDistance;
    for (final branch in navigable) {
      if (branch.latitude == null || branch.longitude == null) {
        continue;
      }
      final distance = _distanceBetweenKm(
        lat,
        lng,
        branch.latitude!,
        branch.longitude!,
      );
      if (bestDistance == null || distance < bestDistance) {
        bestDistance = distance;
        best = branch;
      }
    }

    return best ?? navigable.first;
  }

  bool _branchCanNavigate(PartnerBranch branch) {
    final hasCoordinates =
        branch.latitude != null && branch.longitude != null;
    final hasAddress = branch.city.trim().isNotEmpty ||
        branch.address.trim().isNotEmpty;
    return hasCoordinates || hasAddress;
  }

  /// The discount cards, one per offer. With a single offer what it covers is
  /// part of its card; with several it follows on a card of its own.
  List<Widget> _offerCards() {
    final benefit = partner.benefitDescription.trim();
    final terms = benefit.isNotEmpty
        ? benefit
        : _isOwner
            ? 'لم تُضف تفاصيل ما يشمله الخصم واستثناءاته بعد.'
            : 'لم تُضف تفاصيل ما يشمله الخصم واستثناءاته بعد. تأكد من الشريك قبل الشراء.';
    String subtitle(String value) => value.contains('%')
        ? 'خصم على الفاتورة لأعضاء JOVX'
        : 'ميزة لأعضاء JOVX';

    if (partner.offers.isEmpty) {
      final discount = partner.defaultDiscount > 0
          ? partner.defaultDiscount
          : partner.discount;
      final value = discount > 0 ? '${_discount(discount)}%' : 'ميزة';
      return [
        PartnerOfferCard(
          value: value,
          title: partnerCleanBenefitTitle(
            benefit,
            discount: discount,
            fallback: 'خصم العضوية',
          ),
          subtitle: subtitle(value),
          terms: terms,
        ),
      ];
    }

    final single = partner.offers.length == 1;
    return [
      for (var i = 0; i < partner.offers.length; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        _offerCard(
          partner.offers[i],
          subtitle: subtitle(partnerOfferValueLabel(partner.offers[i])),
          terms: single ? terms : null,
        ),
      ],
      if (!single) ...[
        const SizedBox(height: 8),
        PartnerOfferNotes(terms: terms),
      ],
    ];
  }

  Widget _offerCard(
    PartnerOffer offer, {
    required String subtitle,
    required String? terms,
  }) {
    final branch = _offerBranch(offer);
    final uses = offer.usageLimitPerMember;
    return PartnerOfferCard(
      key: ValueKey('partner-offer-${offer.id}'),
      value: partnerOfferValueLabel(offer),
      title: partnerOfferDisplayTitle(
        offer,
        fallback: partnerCleanBenefitTitle(
          partner.benefitDescription,
          discount: offer.discount,
          fallback: 'خصم العضوية',
        ),
      ),
      subtitle: subtitle,
      conditions: [
        if (offer.minBillSyp > 0)
          PartnerOfferFact(
            'الحد الأدنى للفاتورة',
            '${_money(offer.minBillSyp)} ل.س',
          ),
        if (offer.maxDiscountSyp > 0)
          PartnerOfferFact(
            'الحد الأعلى للتوفير',
            '${_money(offer.maxDiscountSyp)} ل.س',
          ),
        if (uses != null)
          PartnerOfferFact(
            'الاستخدام',
            uses == 1 ? 'مرة لكل عضو' : '$uses مرات لكل عضو',
          ),
        if (branch.isNotEmpty) PartnerOfferFact('متاح في', branch),
      ],
      period: [
        if (offer.startsAt != null)
          PartnerOfferFact('يبدأ في', _date(offer.startsAt!), ltr: true),
        if (offer.endsAt != null)
          PartnerOfferFact('متاح حتى', _date(offer.endsAt!), ltr: true),
      ],
      terms: terms,
    );
  }

  String _offerBranch(PartnerOffer offer) {
    if (offer.branchId.isEmpty) return '';
    for (final branch in partner.branches) {
      if (branch.id == offer.branchId) {
        return branch.name.isEmpty ? branch.locationLabel : branch.name;
      }
    }
    return '';
  }

  Widget _branchCard(
    BuildContext context,
    PartnerBranch branch,
  ) {
    final distance = _branchDistanceKm(branch);
    final location = branch.locationLabel.trim();
    final branchName = branch.name.trim();
    final title = branchName.isNotEmpty
        ? branchName
        : location.isNotEmpty
            ? location.split('—').first.trim()
            : 'الموقع';
    final showLocation = location.isNotEmpty && location != title;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _accentSoft,
              borderRadius: BorderRadius.circular(JovxRadii.md),
            ),
            child: Icon(
              Icons.location_on_outlined,
              color: _accentColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: JovxColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (showLocation) ...[
                  const SizedBox(height: 2),
                  Text(
                    location,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: JovxColors.gray,
                        ),
                  ),
                ],
                if (distance != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    _distanceLabel(distance),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: JovxColors.emerald,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
          ),
          if (_branchCanNavigate(branch))
            IconButton(
              tooltip: 'فتح الاتجاهات',
              onPressed: () => _openDirections(context, branch),
              icon: const Icon(
                Icons.directions_outlined,
                color: JovxColors.evergreen,
              ),
            ),
        ],
      ),
    );
  }

  Widget _openingHours(BuildContext context) {
    final todayKey = _dayKey(DateTime.now().weekday);
    final reliableKeys = _orderedDays.where((key) {
      return _hoursRowIsReliable(partner.openingHours[key]);
    }).toList();
    final todayRaw = partner.openingHours[todayKey];
    final today = todayRaw is Map
        ? Map<String, dynamic>.from(todayRaw)
        : const <String, dynamic>{};
    final todayReliable = _hoursRowIsReliable(todayRaw);
    final openNow = todayReliable ? _isOpenNow(today) : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        children: [
          if (todayReliable) ...[
            Row(
              children: [
                const Icon(
                  Icons.today_outlined,
                  color: JovxColors.emerald,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'اليوم',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  _hoursText(today),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: JovxColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (openNow != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: openNow
                          ? JovxColors.mintSoft
                          : JovxColors.warmSoft,
                      borderRadius: BorderRadius.circular(JovxRadii.pill),
                    ),
                    child: Text(
                      openNow ? 'مفتوح' : 'مغلق',
                      style: TextStyle(
                        color: openNow
                            ? JovxColors.emerald
                            : JovxColors.warning,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (reliableKeys.length > 1) const Divider(height: 24),
          ],
          ...reliableKeys.where((key) => !todayReliable || key != todayKey).map(
            (key) {
              final raw = partner.openingHours[key];
              final day = Map<String, dynamic>.from(raw as Map);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 78,
                      child: Text(
                        _dayLabels[key] ?? key,
                        style: const TextStyle(
                          color: JovxColors.gray,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _hoursText(day),
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: JovxColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openDirections(
    BuildContext context,
    PartnerBranch branch,
  ) async {
    await _launch(context, partnerDirectionsUri(partner.name, branch));
  }

  double? _branchDistanceKm(PartnerBranch branch) {
    // A Spring store has the server's distance, or none.
    for (final store in _springStores) {
      if (store.id == branch.id) return store.distanceKm;
    }
    final lat = userLatitude ??
        controller.userLatitude;
    final lng = userLongitude ??
        controller.userLongitude;

    if (lat == null ||
        lng == null ||
        branch.latitude == null ||
        branch.longitude == null) {
      return null;
    }

    return _distanceBetweenKm(
      lat,
      lng,
      branch.latitude!,
      branch.longitude!,
    );
  }

  Future<void> _launchWeb(
    BuildContext context,
    String raw,
  ) async {
    final clean = raw.trim();
    if (clean.isEmpty) return;

    Uri? uri = Uri.tryParse(clean);
    if (uri == null || !uri.hasScheme) {
      uri = Uri.tryParse('https://$clean');
    }

    if (uri == null) {
      _launchError(context);
      return;
    }

    await _launch(context, uri);
  }

  Future<void> _launch(
    BuildContext context,
    Uri uri,
  ) async {
    try {
      final ok = await (widget.launchUri?.call(uri) ??
          launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          ));
      if (!ok && context.mounted) {
        _launchError(context);
      }
    } catch (_) {
      if (context.mounted) {
        _launchError(context);
      }
    }
  }

  void _launchError(BuildContext context) {
    showJovxSnack(context, 'تعذر فتح الرابط على هذا الجهاز.');
  }

  Widget _sectionTitle(
    BuildContext context,
    String title,
    IconData icon, {
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _accentSoft,
            borderRadius: BorderRadius.circular(
              JovxRadii.sm,
            ),
          ),
          child: Icon(
            icon,
            color: _accentColor,
            size: 17,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(
                  color: JovxColors.evergreen,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          Flexible(child: trailing),
        ],
      ],
    );
  }
}


class _HeroActionButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  const _HeroActionButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? JovxColors.warmSoft.withValues(alpha: .96)
            : Colors.white.withValues(alpha: .94),
        shape: const CircleBorder(),
        elevation: 1,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              size: 19,
              color: active ? JovxColors.warmAccent : JovxColors.evergreen,
            ),
          ),
        ),
      ),
    );
  }
}


class _PremiumDetailTag extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PremiumDetailTag({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: JovxColors.evergreen
            .withValues(alpha: .80),
        borderRadius:
            BorderRadius.circular(JovxRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: JovxColors.warmAccent,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomReachAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Future<void> Function() onTap;
  final bool emphasized;

  const _BottomReachAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: emphasized
          ? FilledButton.icon(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: JovxColors.evergreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(JovxRadii.md),
                ),
              ),
              icon: Icon(icon, size: 17),
              label: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: JovxColors.evergreen,
                backgroundColor: JovxColors.white,
                side: const BorderSide(color: JovxColors.lightGray),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(JovxRadii.md),
                ),
              ),
              icon: Icon(icon, size: 17),
              label: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }
}

class _SecondaryLinkButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Future<void> Function() onTap;

  const _SecondaryLinkButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: JovxColors.gray,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
      icon: Icon(icon, size: 16),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

const _orderedDays = <String>[
  'sun',
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
];

const _dayLabels = <String, String>{
  'sun': 'الأحد',
  'mon': 'الاثنين',
  'tue': 'الثلاثاء',
  'wed': 'الأربعاء',
  'thu': 'الخميس',
  'fri': 'الجمعة',
  'sat': 'السبت',
};

String _dayKey(int weekday) {
  switch (weekday) {
    case DateTime.monday:
      return 'mon';
    case DateTime.tuesday:
      return 'tue';
    case DateTime.wednesday:
      return 'wed';
    case DateTime.thursday:
      return 'thu';
    case DateTime.friday:
      return 'fri';
    case DateTime.saturday:
      return 'sat';
    case DateTime.sunday:
    default:
      return 'sun';
  }
}

bool _hoursRowIsReliable(dynamic raw) {
  if (raw is! Map) return false;
  final day = Map<String, dynamic>.from(raw);
  if (day['closed'] == true) return true;
  final open = _minutes((day['open'] ?? '').toString());
  final close = _minutes((day['close'] ?? '').toString());
  return open != null && close != null;
}

String _hoursText(Map<String, dynamic> day) {
  if (day.isEmpty) return 'غير منشور';
  if (day['closed'] == true) return 'مغلق';

  final open = (day['open'] ?? '').toString().trim();
  final close = (day['close'] ?? '').toString().trim();

  if (open.isEmpty || close.isEmpty) return 'غير منشور';
  return '${_clockText(open)} – ${_clockText(close)}';
}

String _clockText(String value) {
  final totalMinutes = _minutes(value);
  if (totalMinutes == null) return value;

  final hour24 = totalMinutes ~/ 60;
  final minute = totalMinutes % 60;
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final period = hour24 < 12 ? 'ص' : 'م';
  return '$hour12:${minute.toString().padLeft(2, '0')} $period';
}

bool? _isOpenNow(Map<String, dynamic> day) {
  if (day.isEmpty) return null;
  if (day['closed'] == true) return false;

  final open = _minutes((day['open'] ?? '').toString());
  final close = _minutes((day['close'] ?? '').toString());

  if (open == null || close == null) return null;

  final now = DateTime.now();
  final current = now.hour * 60 + now.minute;

  if (open <= close) {
    return current >= open && current <= close;
  }

  return current >= open || current <= close;
}

int? _minutes(String value) {
  final parts = value.split(':');
  if (parts.length != 2) return null;

  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);

  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return null;
  }

  return hour * 60 + minute;
}

String _discount(double value) {
  return value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
}

String _money(int value) => JovxCurrency.format(value);

String _date(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

String _distanceLabel(double km) {
  if (km < 1) {
    return '${(km * 1000).round()} م عنك';
  }
  return '${km.toStringAsFixed(km < 10 ? 1 : 0)} كم عنك';
}

double _distanceBetweenKm(
  double lat1,
  double lon1,
  double lat2,
  double lon2,
) {
  const earthRadiusKm = 6371.0;
  final dLat = _radians(lat2 - lat1);
  final dLon = _radians(lon2 - lon1);
  final a = _sin2(dLat / 2) +
      math.cos(_radians(lat1)) *
          math.cos(_radians(lat2)) *
          _sin2(dLon / 2);
  final c = 2 * math.atan2(
    math.sqrt(a),
    math.sqrt(1 - a),
  );
  return earthRadiusKm * c;
}

double _radians(double degrees) =>
    degrees * (math.pi / 180);

double _sin2(double value) {
  final s = math.sin(value);
  return s * s;
}

