import 'package:flutter/material.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_media_frame.dart';
import '../domain/store_models.dart';
import 'store_cart_screen.dart';
import 'store_controller.dart';
import 'my_orders_entry_screen.dart';
import 'store_product_assets.dart';
import 'store_widgets.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class StoreProductScreen extends StatefulWidget {
  final JovxStoreController store;
  final String productCode;
  final Future<void> Function() onRequireLogin;

  const StoreProductScreen({
    super.key,
    required this.store,
    required this.productCode,
    required this.onRequireLogin,
  });

  @override
  State<StoreProductScreen> createState() => _StoreProductScreenState();
}

class _StoreProductScreenState extends State<StoreProductScreen> {
  int imageIndex = 0;
  @override
  void initState() {
    super.initState();
    widget.store.trackProductView(widget.productCode);
  }


  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final product = widget.store.productById(widget.productCode);
        if (product == null && widget.store.loadingCatalog) {
          return Scaffold(
            appBar: AppBar(title: const Text('تفاصيل المنتج')),
            body: const Center(
              child: SizedBox.square(
                dimension: 30,
                child: CircularProgressIndicator(strokeWidth: 2.6),
              ),
            ),
          );
        }
        if (product == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('المنتج')),
            body: const Center(child: Text('هذا المنتج لم يعد متاحًا.')),
          );
        }
        final images = product.images.isNotEmpty
            ? product.images
            : product.primaryImage.isNotEmpty
                ? [
                    StoreImage(
                      id: '',
                      url: product.primaryImage,
                      thumbUrl: product.primaryThumb,
                      alt: product.name,
                      primary: true,
                      sort: 0,
                    ),
                  ]
                : <StoreImage>[];
        if (imageIndex >= images.length && images.isNotEmpty) imageIndex = 0;
        final price = widget.store.productPrice(product);
        final imageQuarterTurns = storeImageQuarterTurns(product);
        final visibleSpecs = _visibleProductSpecs({
          ...product.specs,
          if (product.specs.containsKey('discount_percent'))
            'discount_percent': product.discountPercent,
        });

        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: const Text('تفاصيل المنتج'),
            actions: [
              IconButton(
                tooltip: 'المفضلة',
                onPressed: () => _toggleFavorite(product),
                icon: Icon(
                  widget.store.isFavorite(product.id)
                      ? Icons.favorite
                      : Icons.favorite_border,
                ),
              ),
              if (product.sellerType != 'partner') Badge(
                isLabelVisible: widget.store.cartCount > 0,
                label: Text('${widget.store.cartCount}'),
                child: IconButton(
                  tooltip: 'السلة',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoreCartScreen(
                        store: widget.store,
                        onRequireLogin: widget.onRequireLogin,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.shopping_bag_outlined),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 84),
            children: [
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(JovxRadii.lg),
                  border: Border.all(color: JovxColors.lightGray),
                  boxShadow: const [],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    JovxMediaFrame(
                      policy: JovxMediaPolicy.productDetail,
                      borderRadius: BorderRadius.zero,
                      backgroundColor: Colors.white,
                      builder: (context, fit, alignment) => images.isEmpty
                          ? _DefaultStoreProductImage(
                              productCode: product.id,
                            )
                          : InteractiveViewer(
                              minScale: 1,
                              maxScale: 4,
                              child: _NetworkOrDefaultProductImage(
                                url: images[imageIndex].url,
                                productCode: product.id,
                                fit: fit,
                                alignment: alignment,
                                quarterTurns: imageQuarterTurns,
                              ),
                            ),
                    ),
                    if (images.length > 1)
                      SizedBox(
                        height: 78,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(JovxSpacing.xs),
                          scrollDirection: Axis.horizontal,
                          itemCount: images.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) => InkWell(
                            onTap: () => setState(() => imageIndex = index),
                            borderRadius: BorderRadius.circular(JovxRadii.sm),
                            child: Container(
                              width: 62,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(JovxRadii.sm),
                                border: Border.all(
                                  width: imageIndex == index ? 2 : 1,
                                  color: imageIndex == index
                                      ? JovxColors.emerald
                                      : Theme.of(context).dividerColor,
                                ),
                              ),
                              child: _NetworkOrDefaultProductImage(
                                url: images[index].thumbUrl.isNotEmpty
                                    ? images[index].thumbUrl
                                    : images[index].url,
                                productCode: product.id,
                                fit: BoxFit.cover,
                                quarterTurns: imageQuarterTurns,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  StoreBadge('${widget.store.viewCountFor(product)} مشاهدة', icon: Icons.visibility_outlined),
                  if (product.sellerType == 'partner')
                    StoreBadge('تكسب ${product.rewardPoints} نقطة لكل قطعة', icon: Icons.stars_rounded, value: true),
                  if (product.exclusive)
                    const StoreBadge('حصري للأعضاء', icon: Icons.lock_outline),
                  if (product.featured)
                    const StoreBadge('مختار', icon: Icons.auto_awesome_outlined),
                  if (product.discountPercent > 0)
                    StoreBadge('خصم ${product.discountPercent}%', value: true),
                  if (product.offerActive && product.offerEnd != null)
                    const StoreBadge('عرض محدود', icon: Icons.timer_outlined),
                ],
              ),
              const SizedBox(height: 9),
              if (product.brand.isNotEmpty)
                Text(
                  product.brand,
                  style: const TextStyle(
                    color: JovxColors.emerald,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              Text(
                product.name,
                style: const TextStyle(
                  color: JovxColors.evergreen,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text('${product.seller} · ${product.category}'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(JovxSpacing.md),
                decoration: BoxDecoration(
                  color: JovxColors.mintSoft,
                  borderRadius: BorderRadius.circular(JovxRadii.md),
                  border: Border.all(color: JovxColors.lightGray),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.local_offer_outlined,
                            size: 18,
                            color: JovxColors.emerald,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            widget.store.isMember &&
                                    product.memberPrice != null &&
                                    product.memberPrice != product.price
                                ? 'سعر العضو'
                                : 'السعر الحالي',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        storeMoney(price),
                        style: const TextStyle(
                          color: JovxColors.evergreen,
                          fontSize: 29,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (product.memberPrice != null &&
                          product.memberPrice != product.price) ...[
                        const SizedBox(height: 7),
                        if (widget.store.isMember)
                          Wrap(
                            spacing: 14,
                            runSpacing: 5,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'السعر العام ${storeMoney(product.price)}',
                                style: const TextStyle(
                                  color: JovxColors.gray,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              Text(
                                'توفير ${storeMoney(product.memberSaving)}',
                                style: const TextStyle(
                                  color: JovxColors.emerald,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        else
                          Text(
                            'سعر عضو JOVX: ${storeMoney(product.memberPrice!)}',
                            style: const TextStyle(
                              color: JovxColors.emerald,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StoreInfoTile(
                      icon: Icons.storefront_outlined,
                      title: product.seller,
                      subtitle: 'البائع',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StoreInfoTile(
                      icon: fulfillmentIcon(product.fulfillment),
                      title: widget.store.canOrderProduct(product) ? fulfillmentLabel(product.fulfillment) : 'غير متاح للطلب حالياً',
                      subtitle: 'طريقة الاستلام',
                    ),
                  ),
                ],
              ),
              if (product.description.isNotEmpty) ...[
                const SizedBox(height: 13),
                const Text(
                  'الوصف',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 7),
                Text(product.description, style: const TextStyle(height: 1.55)),
              ],
              if (visibleSpecs.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'المواصفات',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...visibleSpecs.take(12).map(
                      (entry) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_productSpecLabel(entry.key)),
                        trailing: SizedBox(
                          width: 170,
                          child: Text(
                            _productSpecValue(entry.key, entry.value),
                            textAlign: TextAlign.end,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
              ],
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(fulfillmentIcon(product.fulfillment)),
                        title: Text(widget.store.canOrderProduct(product) ? fulfillmentLabel(product.fulfillment) : 'غير متاح للطلب حالياً'),

                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: Text(
                          _productInventoryLabel(product),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: product.sellerType == 'partner' ? SafeArea(child: Padding(padding: const EdgeInsets.all(JovxSpacing.md), child: Text('الشراء من محل الشريك ببطاقة جوفكس • تكسب ${product.specs['partner_reward_points'] ?? 0} نقطة لكل قطعة', textAlign: TextAlign.center))) : SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: JovxColors.evergreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
                  ),
                  onPressed: product.stock <= 0 || !widget.store.canOrderProduct(product)
                      ? null
                      : () => _addToCart(product),
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(
                    !widget.store.canOrderProduct(product)
                        ? 'غير متاح للطلب حالياً'
                        : product.exclusive && !widget.store.isMember
                        ? 'سجّل الدخول للشراء'
                        : 'أضف للسلة',
                  ),
                ),
                if (product.pointsPrice != null && product.pointsPrice! > 0) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: widget.store.busyAction || widget.store.isFamily
                        ? null
                        : () => _redeemPoints(product),
                    icon: const Icon(Icons.stars_rounded),
                    label: Text(widget.store.isFamily ? 'الاستبدال لصاحب العضوية فقط' : 'استبدال بـ ${product.pointsPrice} نقطة'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _toggleFavorite(StoreProduct product) async {
    if (!widget.store.isMember) {
      await widget.onRequireLogin();
      return;
    }
    try {
      await widget.store.toggleFavorite(product.id);
    } on JovxApiException catch (e) {
      if (!mounted) return;
      _message(_productError(e.code));
    }
  }

  Future<void> _addToCart(StoreProduct product) async {
    if (product.exclusive && !widget.store.isMember) {
      await widget.onRequireLogin();
      return;
    }
    try {
      final added = await widget.store.addToCart(product);
      if (!mounted) return;
      _message(added ? 'تمت الإضافة إلى السلة' : 'وصلت للكمية المتاحة بالمخزون');
    } on JovxApiException catch (e) {
      if (e.code == 'AUTH_REQUIRED') {
        await widget.onRequireLogin();
        return;
      }
      if (mounted) _message(_productError(e.code));
    }
  }

  Future<void> _redeemPoints(StoreProduct product) async {
    if (!widget.store.isMember) {
      await widget.onRequireLogin();
      return;
    }
    if ((product.pointsPrice ?? 0) > widget.store.memberPoints) {
      _message('رصيد النقاط غير كافٍ');
      return;
    }
    final ok = await showJovxConfirm(
      context,
      title: 'استبدال بالنقاط',
      body: 'استبدال ${product.pointsPrice} نقطة مقابل ${product.name}؟',
      confirmText: 'استبدال',
    );
    if (!ok || !mounted) return;
    try {
      final result = await widget.store.redeemPoints(product);
      if (!mounted) return;
      _message('تم الاستبدال · ${result['order_number'] ?? ''}');
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MyOrdersEntryScreen(controller: widget.store.app)),
      );
    } on JovxApiException catch (e) {
      if (mounted) _message(_productError(e.code));
    }
  }

  void _message(String text) {
    showJovxSnack(context, text);
  }
}


class _StoreInfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _StoreInfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: JovxColors.mintSoft,
              borderRadius: BorderRadius.circular(JovxRadii.sm),
            ),
            child: Icon(icon, color: JovxColors.emerald, size: 19),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: JovxColors.gray, fontSize: 10.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


List<MapEntry<String, dynamic>> _visibleProductSpecs(Map<String, dynamic> specs) {
  const hidden = {
    'qa_case',
    'test_data',
    'source',
    'smart_merchant',
    'inventory_mode',
    'jovx_pricing_mode',
    'barcode',
  };
  return specs.entries.where((entry) {
    final key = entry.key.trim().toLowerCase();
    if (key.isEmpty || key.startsWith('_') || hidden.contains(key)) return false;
    final value = entry.value;
    if (value == null) return false;
    if (value is String && value.trim().isEmpty) return false;
    return true;
  }).toList();
}

String _productSpecLabel(String key) {
  const labels = {
    'size': 'الحجم',
    'ingredients': 'المكونات',
    'allergens': 'مسببات الحساسية',
    'caffeine': 'الكافيين',
    'temperature': 'درجة التقديم',
    'portion': 'الحصة',
    'serving': 'طريقة التقديم',
    'sweetness': 'درجة الحلاوة',
    'color': 'اللون',
    'material': 'الخامة',
    'weight': 'الوزن',
    'weight_g': 'الوزن',
    'unit': 'الوحدة',
    'discount_percent': 'نسبة الخصم',
    'brand': 'العلامة التجارية',
  };
  final normalized = key.trim().toLowerCase();
  return labels[normalized] ?? key.replaceAll('_', ' ');
}

String _productSpecValue(String key, dynamic value) {
  if (value is List) {
    return value.map((item) => _productSpecValue(key, item)).join('، ');
  }
  if (value is bool) return value ? 'نعم' : 'لا';
  final raw = value.toString().trim();
  final normalizedKey = key.trim().toLowerCase();
  if (normalizedKey == 'weight_g' && raw.isNotEmpty) return '$raw غرام';
  if (normalizedKey == 'discount_percent' && raw.isNotEmpty) return '$raw%';
  const values = {
    'pickup': 'استلام من الفرع',
    'delivery': 'غير متاح حالياً',
    'both': 'استلام من الفرع',
    'hot': 'ساخن',
    'cold': 'بارد',
    'iced': 'بارد',
    'low': 'خفيف',
    'medium': 'متوسط',
    'high': 'مرتفع',
  };
  return values[raw.toLowerCase()] ?? raw;
}

String _productInventoryLabel(StoreProduct product) {
  if (product.stock > 0 && product.specs['inventory_mode'] == 'untracked') return 'متوفر دائمًا';
  if (product.stock <= 0) return 'نفد من المخزون';
  if (product.stock <= 3) return 'بقي ${product.stock} فقط';
  return 'متوفر · ${product.stock}';
}

String _productError(String code) {
  const map = {
    'JOVX_STORE_PICKUP_NOT_AVAILABLE': 'هذا المنتج غير متاح للاستلام من الفرع حالياً.',
    'JOVX_POINTS_INSUFFICIENT': 'رصيد النقاط غير كافٍ.',
    'JOVX_STORE_POINTS_NOT_AVAILABLE': 'هذا المنتج غير متاح بالنقاط.',
    'JOVX_STORE_POINTS_JOVX_ONLY': 'الاستبدال بالنقاط متاح لمنتجات JOVX فقط.',
    'JOVX_STORE_OUT_OF_STOCK': 'نفد المنتج من المخزون.',
    'JOVX_STORE_PRODUCT_UNAVAILABLE': 'هذا المنتج لم يعد متاحًا.',
    'POINTS_IDEMPOTENCY_STORAGE_UNAVAILABLE':
        'تعذر تجهيز طلب استبدال آمن على هذا الجهاز.',
    'POINTS_IDEMPOTENCY_CLEANUP_PENDING':
        'قد يكون الاستبدال تم بالفعل. أعد المحاولة للتحقق دون خصم جديد.',
    'NETWORK_TIMEOUT': 'الاتصال بطيء. حاول مرة ثانية.',
    'NETWORK_ERROR': 'تعذر الاتصال. تحقق من الإنترنت وحاول مجددًا.',
  };
  return map[code] ?? 'تعذر تنفيذ العملية.';
}


class _DefaultStoreProductImage extends StatelessWidget {
  final String productCode;

  const _DefaultStoreProductImage({
    required this.productCode,
  });

  @override
  Widget build(BuildContext context) {
    final asset = storeDefaultProductAsset(productCode);
    if (asset.isEmpty) {
      return const Center(
        child: Icon(Icons.inventory_2_outlined, size: 70),
      );
    }
    return Image.asset(
      asset,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}

class _NetworkOrDefaultProductImage extends StatelessWidget {
  final String url;
  final String productCode;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final int quarterTurns;

  const _NetworkOrDefaultProductImage({
    required this.url,
    required this.productCode,
    required this.fit,
    this.alignment = Alignment.center,
    this.quarterTurns = 0,
  });

  @override
  Widget build(BuildContext context) {
    final asset = storeDefaultProductAsset(productCode);
    final image = JovxCachedNetworkImage(
      url: url,
      fit: fit,
      alignment: alignment,
      filterQuality: FilterQuality.high,
      cacheWidth: 980,
      networkWidth: 1080,
      placeholderBuilder: () {
        if (asset.isNotEmpty) {
          return Image.asset(asset, fit: fit, filterQuality: FilterQuality.high);
        }
        return const Center(
          child: Icon(Icons.inventory_2_outlined, size: 60),
        );
      },
      errorBuilder: () {
        if (asset.isNotEmpty) {
          return Image.asset(asset, fit: fit, filterQuality: FilterQuality.high);
        }
        return const Center(
          child: Icon(Icons.broken_image_outlined, size: 60),
        );
      },
    );
    final turns = ((quarterTurns % 4) + 4) % 4;
    return turns == 0 ? image : RotatedBox(quarterTurns: turns, child: image);
  }
}
