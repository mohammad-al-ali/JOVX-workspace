import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/network/jovx_image_headers.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/storage/jovx_disk_image_cache.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../card/presentation/card_screen.dart';
import '../../experience/data/experience_repository.dart';
import '../../store/domain/store_models.dart';
import '../../store/presentation/store_controller.dart';
import '../../store/presentation/store_product_screen.dart';
import '../../store/presentation/store_widgets.dart';
import '../../store/presentation/store_member_gate.dart';
import '../domain/partner_experience_utils.dart';
import 'partner_cover_template.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class PartnerDetailsScreen extends StatefulWidget {
  final JovxController controller;
  final PartnerSummary partner;
  final double? userLatitude;
  final double? userLongitude;

  const PartnerDetailsScreen({
    super.key,
    required this.controller,
    required this.partner,
    this.userLatitude,
    this.userLongitude,
  });

  @override
  State<PartnerDetailsScreen> createState() => _PartnerDetailsScreenState();
}

class _PartnerDetailsScreenState extends State<PartnerDetailsScreen> {
  static final Map<String, Color> _partnerAccentCache = <String, Color>{};

  final TextEditingController _storeSearchController = TextEditingController();
  Color? _partnerAccent;
  int _selectedTab = 0;
  bool _openingCard = false;
  String _storeCategory = 'الكل';
  String _storeSort = 'recommended';
  String _storeQuery = '';

  JovxController get controller => widget.controller;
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

  Color get _accentSurface => _partnerAccent == null
      ? JovxColors.white
      : Color.lerp(JovxColors.white, _accentColor, .035)!;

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
    unawaited(_loadPartnerAccent());
    _scheduleInitialData();
  }

  void _scheduleInitialData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (controller.loggedIn && controller.experience == null) {
        unawaited(controller.loadExperience());
      }
      if (controller.storeProducts == null) {
        unawaited(controller.loadStore());
      }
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
    _storeSearchController.dispose();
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
      animation: controller,
      builder: (context, _) {
        final favorite =
            controller.experience?.favorites.contains(partner.id) == true;
        final stat = memberPartnerStat(controller.experience, partner.id);
        final hasOfferValue = partner.benefitDescription.trim().isNotEmpty ||
            partner.offers.isNotEmpty ||
            partner.defaultDiscount > 0 ||
            partner.discount > 0;
        final hasMemberValue =
            controller.loggedIn && stat != null && stat.visits > 0;
        final showFirstSavingHint =
            controller.loggedIn && !hasMemberValue && hasOfferValue;
        final visibleBranches = _visibleBranches;
        final partnerProducts = (controller.storeProducts ?? const <StoreProduct>[])
            .where((product) => product.partnerId == partner.id)
            .toList();
        final hasStore = partnerProducts.isNotEmpty;

        // If products disappear after a refresh, never leave the user on a dead tab.
        if (!hasStore && _selectedTab == 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _selectedTab == 1) setState(() => _selectedTab = 0);
          });
        }

        return Scaffold(
          backgroundColor: JovxColors.softWhite,
          bottomNavigationBar:
              _hasPrimaryReachActions ? _bottomReachBar(context) : null,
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
              bottom: false,
              child: CustomScrollView(
                slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverToBoxAdapter(child: _hero(context, favorite)),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: FilledButton.icon(
                      onPressed: _openMembershipCard,
                      icon: const Icon(Icons.qr_code_rounded),
                      label: const Text('استخدم بطاقتي'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _accentDeep,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: _partnerTabs(
                      context,
                      hasStore: hasStore,
                      productCount: partnerProducts.length,
                    ),
                  ),
                ),
                if (_selectedTab == 0 || !hasStore)
                  ..._overviewSlivers(
                    context,
                    stat: stat,
                    hasMemberValue: hasMemberValue,
                    hasOfferValue: hasOfferValue,
                    showFirstSavingHint: showFirstSavingHint,
                    visibleBranches: visibleBranches,
                  )
                else
                  ..._storeSlivers(context, partnerProducts),
                SliverToBoxAdapter(
                  child: SizedBox(height: _hasPrimaryReachActions ? 18 : 34),
                ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openMembershipCard() async {
    if (_openingCard) return;
    _openingCard = true;
    try {
      if (!controller.loggedIn) {
        final go = await showJovxConfirm(
          context,
          title: 'تسجيل الدخول مطلوب',
          body: 'سجّل دخولك لعرض بطاقتك واستخدامها لدى الشريك.',
          confirmText: 'تسجيل الدخول',
        );
        if (!go || !mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        if (controller.guest) {
          controller.leaveGuest();
        } else {
          await controller.logout();
        }
        return;
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('استخدم بطاقتي')),
            body: AnimatedBuilder(
              animation: controller,
              builder: (_, _) => CardScreen(controller: controller),
            ),
          ),
        ),
      );
    } finally {
      _openingCard = false;
    }
  }

  Widget _discountTerms(BuildContext context) {
    final terms = partner.benefitDescription.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _accentSoft,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: _accentLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تفاصيل وشروط الخصم',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            terms.isNotEmpty
                ? terms
                : 'لم تُضف تفاصيل ما يشمله الخصم واستثناءاته بعد. تأكد من الشريك قبل الشراء.',
            style: const TextStyle(fontSize: 13, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _partnerTabs(
    BuildContext context, {
    required bool hasStore,
    required int productCount,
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
    required PartnerStat? stat,
    required bool hasMemberValue,
    required bool hasOfferValue,
    required bool showFirstSavingHint,
    required List<PartnerBranch> visibleBranches,
  }) {
    final children = <Widget>[];

    if (hasMemberValue) {
      children.addAll([
        const SizedBox(height: 10),
        _memberValue(stat!),
      ]);
    }
    if (hasOfferValue) {
      children.addAll([
        const SizedBox(height: 14),
        _sectionTitle(context, 'خصمك هنا', Icons.local_offer_outlined),
        const SizedBox(height: 8),
        _offers(context),
        const SizedBox(height: 8),
        _discountTerms(context),
        if (showFirstSavingHint) ...[
          const SizedBox(height: 4),
          const _FirstSavingHint(),
        ],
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

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList(delegate: SliverChildListDelegate(children)),
      ),
    ];
  }

  List<Widget> _storeSlivers(
    BuildContext context,
    List<StoreProduct> allProducts,
  ) {
    final categories = <String>{
      for (final product in allProducts)
        if (product.category.trim().isNotEmpty) product.category.trim(),
    }.toList()
      ..sort();

    if (_storeCategory != 'الكل' && !categories.contains(_storeCategory)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _storeCategory != 'الكل') {
          setState(() => _storeCategory = 'الكل');
        }
      });
    }

    final query = _storeQuery.trim().toLowerCase();
    var products = allProducts.where((product) {
      final categoryMatches =
          _storeCategory == 'الكل' || product.category.trim() == _storeCategory;
      if (!categoryMatches) return false;
      if (query.isEmpty) return true;
      return product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query) ||
          product.brand.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query);
    }).toList();

    switch (_storeSort) {
      case 'price_low':
        products.sort((a, b) => a
            .effectivePrice(member: controller.loggedIn)
            .compareTo(b.effectivePrice(member: controller.loggedIn)));
        break;
      case 'price_high':
        products.sort((a, b) => b
            .effectivePrice(member: controller.loggedIn)
            .compareTo(a.effectivePrice(member: controller.loggedIn)));
        break;
      case 'discount':
        products.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
        break;
      default:
        products.sort((a, b) {
          if (a.featured != b.featured) return a.featured ? -1 : 1;
          if (a.stock <= 0 && b.stock > 0) return 1;
          if (b.stock <= 0 && a.stock > 0) return -1;
          return a.name.compareTo(b.name);
        });
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _accentSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.storefront_rounded,
                      color: _accentColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'متجر ${partner.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: JovxColors.evergreen,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${allProducts.length} ${allProducts.length == 1 ? 'منتج' : 'منتجات'} متاحة',
                          style: const TextStyle(
                            color: JovxColors.gray,
                            fontSize: 10.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _storeSearchController,
                onChanged: (value) => setState(() => _storeQuery = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'ابحث داخل متجر ${partner.name}',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _storeQuery.trim().isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'مسح البحث',
                          onPressed: () {
                            _storeSearchController.clear();
                            setState(() => _storeQuery = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: _accentSurface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(JovxRadii.md),
                    borderSide: BorderSide(color: _accentLine),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(JovxRadii.md),
                    borderSide: BorderSide(color: _accentLine),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(JovxRadii.md),
                    borderSide: BorderSide(
                      color: _accentColor,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              if (categories.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 7),
                    itemBuilder: (context, index) {
                      final value = index == 0 ? 'الكل' : categories[index - 1];
                      return _StoreCategoryChip(
                        label: value,
                        selected: _storeCategory == value,
                        selectedColor: _accentDeep,
                        onTap: () => setState(() => _storeCategory = value),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      products.isEmpty
                          ? 'لا توجد نتائج'
                          : '${products.length} ${products.length == 1 ? 'نتيجة' : 'نتائج'}',
                      style: const TextStyle(
                        color: JovxColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    initialValue: _storeSort,
                    tooltip: 'ترتيب المنتجات',
                    onSelected: (value) => setState(() => _storeSort = value),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'recommended', child: Text('المقترحة أولًا')),
                      PopupMenuItem(value: 'price_low', child: Text('السعر: الأقل أولًا')),
                      PopupMenuItem(value: 'price_high', child: Text('السعر: الأعلى أولًا')),
                      PopupMenuItem(value: 'discount', child: Text('أكبر خصم أولًا')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(
                        color: JovxColors.white,
                        borderRadius: BorderRadius.circular(JovxRadii.sm),
                        border: Border.all(color: JovxColors.lightGray),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swap_vert_rounded, size: 17, color: JovxColors.emerald),
                          SizedBox(width: 5),
                          Text(
                            'ترتيب',
                            style: TextStyle(
                              color: JovxColors.ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      if (products.isEmpty)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          sliver: SliverToBoxAdapter(child: _storeEmptyState()),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) => _partnerProductGridCard(context, products[index]),
              childCount: products.length,
              addAutomaticKeepAlives: false,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: .66,
            ),
          ),
        ),
    ];
  }

  Widget _storeEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, size: 34, color: JovxColors.gray),
          SizedBox(height: 9),
          Text(
            'ما لقينا منتجات بهذه المواصفات',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: JovxColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'غيّر البحث أو التصنيف وشوف باقي منتجات الشريك.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: JovxColors.gray,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _partnerProductGridCard(BuildContext context, StoreProduct product) {
    final price = product.effectivePrice(member: controller.loggedIn);
    final hasMemberPrice = controller.loggedIn &&
        product.memberPrice != null &&
        product.memberPrice! < product.price;
    final saving = hasMemberPrice ? product.memberSaving : 0;

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      borderOnForeground: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFD5DED5), width: 1.2),
      ),
      child: InkWell(
        onTap: () => _openStoreProduct(context, product),
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                    child: StoreProductImage(
                      product: product,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                  if (product.discountPercent > 0)
                    PositionedDirectional(
                      start: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: JovxColors.warmAccent,
                          borderRadius: BorderRadius.circular(JovxRadii.pill),
                        ),
                        child: Text(
                          '${product.discountPercent}%',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: JovxColors.evergreen,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (product.stock <= 0)
                    PositionedDirectional(
                      end: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .94),
                          borderRadius: BorderRadius.circular(JovxRadii.pill),
                        ),
                        child: const Text(
                          'نفد',
                          style: TextStyle(
                            color: JovxColors.error,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: JovxColors.ink,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      storeMoney(price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: JovxColors.emerald,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (hasMemberPrice) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              storeMoney(product.price),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: JovxColors.gray,
                                fontSize: 9.2,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                          if (saving > 0)
                            Text(
                              'وفّرت ${storeMoney(saving)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: JovxColors.success,
                                fontSize: 8.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openStoreProduct(
    BuildContext context,
    StoreProduct product,
  ) async {
    final store = JovxStoreController.shared(app: controller);
    await store.initialize();
    if (!context.mounted) {
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StoreProductScreen(
          store: store,
          productCode: product.id,
          onRequireLogin: () => requireStoreMemberLogin(context, controller),
        ),
      ),
    );
  }

  Widget _memberValue(
    PartnerStat stat,
  ) {
    final operationLabel = partnerOperationLabel(stat.visits);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _partnerAccent == null
            ? JovxColors.mintSoft.withValues(alpha: .52)
            : Color.lerp(JovxColors.white, _accentColor, .075),
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(
          color: _partnerAccent == null
              ? JovxColors.emerald.withValues(alpha: .12)
              : _accentColor.withValues(alpha: .13),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: JovxColors.white,
              borderRadius: BorderRadius.circular(JovxRadii.md),
            ),
            child: Icon(
              Icons.workspace_premium_outlined,
              color: _accentColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'قيمة عضويتك',
                  style: TextStyle(
                    color: JovxColors.gray,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 5,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'وفّرت ${partnerMoney(stat.savings)}',
                      style: const TextStyle(
                        color: JovxColors.evergreen,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Text(
                      '·',
                      style: TextStyle(
                        color: JovxColors.warmAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      operationLabel,
                      style: const TextStyle(
                        color: JovxColors.ink,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (stat.lastVisitAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'آخر عملية ${_date(stat.lastVisitAt!)}',
                    style: const TextStyle(
                      color: JovxColors.gray,
                      fontSize: 9.8,
                      fontWeight: FontWeight.w700,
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

  Widget _hero(
    BuildContext context,
    bool favorite,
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
                PositionedDirectional(
                  start: 10,
                  top: 10,
                  child: _HeroActionButton(
                    tooltip: 'رجوع',
                    icon: Directionality.of(context) == TextDirection.rtl
                        ? Icons.arrow_forward_rounded
                        : Icons.arrow_back_rounded,
                    onTap: () => Navigator.maybePop(context),
                  ),
                ),
                PositionedDirectional(
                  end: 10,
                  top: 10,
                  child: _HeroActionButton(
                    tooltip: favorite
                        ? 'إزالة من المفضلة'
                        : 'إضافة إلى المفضلة',
                    icon: favorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    active: favorite,
                    onTap: controller.loggedIn
                        ? () async {
                            final ok = await controller.toggleFavorite(partner.id);
                            if (!ok && context.mounted && controller.experienceError.isNotEmpty) {
                              showJovxSnack(context, controller.experienceError);
                            }
                          }
                        : () => _memberOnly(context),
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

  double? _partnerDistanceKm() {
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

  List<PartnerBranch> get _visibleBranches =>
      partner.branches.where(_branchHasDisplayValue).toList();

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
      partner.whatsapp.trim().isNotEmpty ||
      _preferredBranch() != null;

  Widget _bottomReachBar(BuildContext context) {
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

    if (partner.whatsapp.trim().isNotEmpty) {
      actions.add(
        Expanded(
          child: _BottomReachAction(
            icon: Icons.chat_outlined,
            label: 'واتساب',
            emphasized: actions.isEmpty,
            onTap: () {
              final digits = partner.whatsapp.replaceAll(
                RegExp(r'[^0-9]'),
                '',
              );
              return _launch(
                context,
                Uri.https('wa.me', '/$digits'),
              );
            },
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

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
        decoration: BoxDecoration(
          color: JovxColors.white,
          border: Border(
            top: BorderSide(
              color: JovxColors.lightGray.withValues(alpha: .85),
            ),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x120D1B16),
              blurRadius: 18,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var index = 0; index < actions.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              actions[index],
            ],
          ],
        ),
      ),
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

  Widget _offers(BuildContext context) {
    if (partner.offers.isEmpty) {
      final benefit = partner.benefitDescription.trim();
      final discount = partner.defaultDiscount > 0
          ? partner.defaultDiscount
          : partner.discount;
      return _BenefitCard(
        value: discount > 0 ? '${_discount(discount)}%' : 'ميزة',
        title: partnerCleanBenefitTitle(
          benefit,
          discount: discount,
          fallback: 'خصم العضوية',
        ),
        details: const [],
      );
    }

    return Column(
      children: partner.offers.map((offer) {
        final details = <String>[];
        final branch = _offerBranch(offer);
        if (branch.isNotEmpty) {
          details.add('متاح في $branch');
        }
        if (offer.minBillSyp > 0) {
          details.add('الحد الأدنى للفاتورة ${_money(offer.minBillSyp)} SYP');
        }
        if (offer.maxDiscountSyp > 0) {
          details.add('الحد الأعلى للتوفير ${_money(offer.maxDiscountSyp)} SYP');
        }
        if (offer.usageLimitPerMember != null) {
          details.add('متاح ${offer.usageLimitPerMember} مرة لكل عضو');
        }
        if (offer.startsAt != null) {
          details.add('يبدأ في ${_date(offer.startsAt!)}');
        }
        if (offer.endsAt != null) {
          details.add('متاح حتى ${_date(offer.endsAt!)}');
        }

        final fallback = partnerCleanBenefitTitle(
          partner.benefitDescription,
          discount: offer.discount,
          fallback: 'خصم العضوية',
        );

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _BenefitCard(
            value: partnerOfferValueLabel(offer),
            title: partnerOfferDisplayTitle(
              offer,
              fallback: fallback,
            ),
            details: details,
          ),
        );
      }).toList(),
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
    final hasCoordinates =
        branch.latitude != null && branch.longitude != null;

    final query = hasCoordinates
        ? '${branch.latitude},${branch.longitude}'
        : [
            partner.name,
            branch.city,
            branch.address,
          ].where((e) => e.trim().isNotEmpty).join(' ');

    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': query,
      },
    );

    await _launch(context, uri);
  }

  double? _branchDistanceKm(PartnerBranch branch) {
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
      final ok = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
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

  void _memberOnly(BuildContext context) {
    showJovxSnack(context, 'المفضلة متاحة بعد تسجيل الدخول كعضو.');
  }

  Widget _sectionTitle(
    BuildContext context,
    String title,
    IconData icon,
  ) {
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
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(
                color: JovxColors.evergreen,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}


class _StoreCategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _StoreCategoryChip({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(JovxRadii.pill),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? selectedColor : JovxColors.white,
          borderRadius: BorderRadius.circular(JovxRadii.pill),
          border: Border.all(
            color: selected ? selectedColor : JovxColors.lightGray,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : JovxColors.ink,
            fontSize: 10.8,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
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

class _FirstSavingHint extends StatelessWidget {
  const _FirstSavingHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 3, end: 3, top: 2),
      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            size: 14,
            color: JovxColors.warmAccent,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'قدّم عضويتك عند الدفع وابدأ أول توفيرك هنا.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: JovxColors.gray,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitCard extends StatelessWidget {
  final String value;
  final String title;
  final List<String> details;

  const _BenefitCard({
    required this.value,
    required this.title,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    final isPercent = value.contains('%');
    final isCash = value.contains(r'$');
    final isGeneric = !isPercent && !isCash;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D1B16),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 74,
            child: isGeneric
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.redeem_outlined,
                        color: JovxColors.warmAccent,
                        size: 24,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        value,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: JovxColors.evergreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isCash ? 'وفّر' : 'خصم',
                        style: const TextStyle(
                          color: JovxColors.gray,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        value,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          color: JovxColors.evergreen,
                          fontSize: isPercent ? 25 : 21,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
          ),
          Container(
            width: 2,
            height: details.isEmpty ? 42 : 58,
            margin: const EdgeInsetsDirectional.only(start: 4, end: 12),
            decoration: BoxDecoration(
              color: JovxColors.warmAccent.withValues(alpha: .72),
              borderRadius: BorderRadius.circular(JovxRadii.pill),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: JovxColors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (final detail in details)
                        _OfferMetaPill(text: detail),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferMetaPill extends StatelessWidget {
  final String text;

  const _OfferMetaPill({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: JovxColors.mintSoft.withValues(alpha: .62),
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: JovxColors.gray,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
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

