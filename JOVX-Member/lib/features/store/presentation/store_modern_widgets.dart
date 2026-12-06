import 'package:flutter/material.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_motion.dart';
import '../domain/store_models.dart';
import 'store_controller.dart';
import 'store_widgets.dart';
import 'store_grid_layout.dart';
import 'jovx_product_card.dart';
import '../../../core/design/jovx_radius.dart';

enum StoreSortMode { recommended, highestDiscount, lowestPrice, newestName }

class StoreFilterState {
  final bool inStockOnly;
  final bool discountedOnly;
  final StoreSortMode sort;

  const StoreFilterState({
    this.inStockOnly = false,
    this.discountedOnly = false,
    this.sort = StoreSortMode.recommended,
  });

  StoreFilterState copyWith({
    bool? inStockOnly,
    bool? discountedOnly,
    StoreSortMode? sort,
  }) => StoreFilterState(
        inStockOnly: inStockOnly ?? this.inStockOnly,
        discountedOnly: discountedOnly ?? this.discountedOnly,
        sort: sort ?? this.sort,
      );

  int get activeCount =>
      (inStockOnly ? 1 : 0) + (discountedOnly ? 1 : 0) + (sort == StoreSortMode.recommended ? 0 : 1);
}

class JovxStoreSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFavorite;
  final bool favoritesOnly;

  const JovxStoreSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onFavorite,
    required this.favoritesOnly,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'ابحث عن احتياجاتك...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(JovxRadii.md),
                borderSide: const BorderSide(color: JovxColors.lightGray),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(JovxRadii.md),
                borderSide: const BorderSide(color: JovxColors.lightGray),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(JovxRadii.md),
                borderSide: const BorderSide(color: JovxColors.emerald, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _SquareAction(
          tooltip: 'المفضلة',
          selected: favoritesOnly,
          onTap: onFavorite,
          icon: favoritesOnly ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        ),

      ],
    );
  }
}

class _SquareAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool selected;

  const _SquareAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected ? JovxColors.mintSoft : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: selected ? JovxColors.emerald : JovxColors.lightGray),
            ),
            child: Icon(icon, color: selected ? JovxColors.evergreen : JovxColors.ink),
          ),
        ),
      ),
    );
  }
}

class JovxStoreCategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const JovxStoreCategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? JovxColors.evergreen : Colors.white,
      borderRadius: BorderRadius.circular(JovxRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
        child: AnimatedContainer(
          duration: JovxMotionSpec.fast,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(JovxRadii.pill),
            border: Border.all(color: selected ? JovxColors.evergreen : JovxColors.lightGray),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : JovxColors.ink,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class JovxStoreSectionTitle extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? trailing;

  const JovxStoreSectionTitle({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: const TextStyle(
                  color: JovxColors.emerald,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(
                  color: JovxColors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.3,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              color: JovxColors.gray,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}

/// A store product in the shared [JovxProductCard], with the store's price for
/// this member, the favourite heart and the views.
class JovxStoreProductCard extends StatelessWidget {
  final StoreProduct product;
  final JovxStoreController store;
  final Future<void> Function(StoreProduct) onFavorite;
  final void Function(StoreProduct) onOpen;

  const JovxStoreProductCard({
    super.key,
    required this.product,
    required this.store,
    required this.onFavorite,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final price = store.productPrice(product);
    return JovxProductCard(
      image: (context, fit, alignment) => StoreProductImage(
        product: product,
        width: double.infinity,
        height: double.infinity,
        fit: fit,
        alignment: alignment,
      ),
      seller: product.seller,
      name: product.name,
      price: price,
      oldPrice: product.price > price ? product.price : null,
      discountPercent: product.discountPercent,
      points: product.sellerType == 'partner' ? product.rewardPoints : 0,
      outOfStock: product.stock <= 0,
      views: store.viewCountFor(product),
      favorite: store.isFavorite(product.id),
      onFavoriteTap: () => onFavorite(product),
      onTap: () => onOpen(product),
    );
  }
}

class JovxStoreSkeletonGrid extends StatefulWidget {
  const JovxStoreSkeletonGrid({super.key});

  @override
  State<JovxStoreSkeletonGrid> createState() => _JovxStoreSkeletonGridState();
}

class _JovxStoreSkeletonGridState extends State<JovxStoreSkeletonGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final shade = Color.lerp(JovxColors.softWhite, JovxColors.lightGray, controller.value)!;
        return LayoutBuilder(builder: (context, constraints) => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: storeProductGridDelegate(context, constraints.maxWidth),
          itemCount: 4,
          itemBuilder: (_, __) => Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(JovxRadii.xl)),
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: DecoratedBox(decoration: BoxDecoration(color: shade, borderRadius: BorderRadius.circular(18)))),
                const SizedBox(height: 10),
                Container(height: 11, decoration: BoxDecoration(color: shade, borderRadius: BorderRadius.circular(JovxRadii.xs))),
                const SizedBox(height: 7),
                FractionallySizedBox(widthFactor: .68, alignment: AlignmentDirectional.centerStart, child: Container(height: 11, decoration: BoxDecoration(color: shade, borderRadius: BorderRadius.circular(JovxRadii.xs)))),
                const SizedBox(height: 12),
                FractionallySizedBox(widthFactor: .55, alignment: AlignmentDirectional.centerStart, child: Container(height: 14, decoration: BoxDecoration(color: shade, borderRadius: BorderRadius.circular(JovxRadii.xs)))),
              ],
            ),
          ),
        ));
      },
    );
  }
}

Future<StoreFilterState?> showStoreFilterSheet(
  BuildContext context, {
  required StoreFilterState initial,
}) {
  return showModalBottomSheet<StoreFilterState>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _StoreFilterSheet(initial: initial),
  );
}

class _StoreFilterSheet extends StatefulWidget {
  final StoreFilterState initial;
  const _StoreFilterSheet({required this.initial});

  @override
  State<_StoreFilterSheet> createState() => _StoreFilterSheetState();
}

class _StoreFilterSheetState extends State<_StoreFilterSheet> {
  late StoreFilterState value;

  @override
  void initState() {
    super.initState();
    value = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: JovxColors.lightGray, borderRadius: BorderRadius.circular(99)))),
            const SizedBox(height: 18),
            const Text('رتّبها على كيفك', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: JovxColors.ink)),
            const SizedBox(height: 4),
            const Text('فلترة سريعة بدون ما نعيد تحميل المتجر.', style: TextStyle(color: JovxColors.gray)),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('متوفر فقط'),
                  avatar: Icon(Icons.check_circle_outline_rounded, size: 17),
                  selected: value.inStockOnly,
                  onSelected: (v) => setState(() => value = value.copyWith(inStockOnly: v)),
                ),
                FilterChip(
                  label: const Text('فيه توفير'),
                  avatar: Icon(Icons.local_offer_outlined, size: 17),
                  selected: value.discountedOnly,
                  onSelected: (v) => setState(() => value = value.copyWith(discountedOnly: v)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text('الترتيب', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            _SortTile(label: 'الأفضل لك', value: StoreSortMode.recommended, group: value.sort, onChanged: (v) => setState(() => value = value.copyWith(sort: v))),
            _SortTile(label: 'أعلى خصم', value: StoreSortMode.highestDiscount, group: value.sort, onChanged: (v) => setState(() => value = value.copyWith(sort: v))),
            _SortTile(label: 'الأقل سعرًا', value: StoreSortMode.lowestPrice, group: value.sort, onChanged: (v) => setState(() => value = value.copyWith(sort: v))),
            _SortTile(label: 'حسب الاسم', value: StoreSortMode.newestName, group: value.sort, onChanged: (v) => setState(() => value = value.copyWith(sort: v))),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => value = const StoreFilterState()),
                    child: const Text('مسح الكل'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, value),
                    child: const Text('عرض النتائج'),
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

class _SortTile extends StatelessWidget {
  final String label;
  final StoreSortMode value;
  final StoreSortMode group;
  final ValueChanged<StoreSortMode> onChanged;

  const _SortTile({required this.label, required this.value, required this.group, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final selected = value == group;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w600)),
      trailing: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? JovxColors.emerald : JovxColors.gray, size: 20),
      onTap: () => onChanged(value),
    );
  }
}


