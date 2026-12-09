import 'package:flutter/material.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_motion.dart';
import '../../home/domain/home_offer.dart';
import '../../home/presentation/home_discount_card.dart' show HomeOfferImage;
import '../domain/store_catalog.dart';
import 'store_grid_layout.dart';
import 'jovx_product_card.dart';
import '../../../core/localization/jovx_store_search_strings.dart';
import '../../../core/localization/jovx_store_strings.dart';
import '../../../core/widgets/jovx_search_row.dart';
import '../../../core/design/jovx_radius.dart';

/// What the filter sheet holds: the stock switch and the order. The server
/// applies both.
class StoreFilterState {
  final bool inStockOnly;
  final StoreOrder order;

  const StoreFilterState({
    this.inStockOnly = false,
    this.order = StoreOrder.recommended,
  });

  StoreFilterState copyWith({bool? inStockOnly, StoreOrder? order}) =>
      StoreFilterState(
        inStockOnly: inStockOnly ?? this.inStockOnly,
        order: order ?? this.order,
      );

  int get activeCount =>
      (inStockOnly ? 1 : 0) + (order == StoreOrder.recommended ? 0 : 1);
}

/// The Store's search row: the shared [JovxSearchRow] of the Partners page,
/// with the filter button and, in the Store tab, the favourites button beside
/// the box.
class JovxStoreSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  /// How many filters are on; shown on the filter button.
  final int filterCount;
  final VoidCallback onFilter;

  /// The list is narrowed to the member's favourites.
  final bool favoritesOnly;

  /// Null where there are no favourites to open (a partner's own page): the
  /// button is then left out.
  final VoidCallback? onFavorites;

  const JovxStoreSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.filterCount,
    required this.onFilter,
    this.favoritesOnly = false,
    this.onFavorites,
  });

  @override
  Widget build(BuildContext context) => JovxSearchRow(
    fieldKey: const Key('store-search'),
    controller: controller,
    hintText: JovxStoreSearchStrings.hint,
    clearTooltip: JovxStoreSearchStrings.clear,
    onChanged: onChanged,
    actions: [
      JovxSearchAction(
        key: const Key('store-filter'),
        icon: Icons.tune_rounded,
        tooltip: JovxStoreSearchStrings.filter,
        onTap: onFilter,
        selected: filterCount > 0,
        count: filterCount,
      ),
      if (onFavorites case final open?)
        JovxSearchAction(
          key: const Key('store-favorites'),
          icon: favoritesOnly
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          tooltip: JovxStoreSearchStrings.favorites,
          onTap: open,
          selected: favoritesOnly,
        ),
    ],
  );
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

/// A partner's product in the shared [JovxProductCard], as the server sent
/// it: the member price with the old price struck out, the points the member
/// earns, and the sold-out veil.
class JovxStoreProductCard extends StatelessWidget {
  final HomeOffer product;
  final VoidCallback onOpen;

  /// Whether the heart is filled; null shows no heart.
  final bool? favorite;
  final VoidCallback? onFavorite;

  JovxStoreProductCard({
    required this.product,
    required this.onOpen,
    this.favorite,
    this.onFavorite,
  }) : super(key: ValueKey('store-product-${product.id}'));

  @override
  Widget build(BuildContext context) => JovxProductCard(
    image: (context, fit, alignment) => HomeOfferImage(url: product.imageUrl),
    seller: product.storeName,
    name: product.name,
    price: product.memberPrice,
    oldPrice: product.price > product.memberPrice ? product.price : null,
    discountPercent: product.discountPercent,
    points: product.points,
    outOfStock: product.outOfStock,
    favorite: favorite,
    onFavoriteTap: onFavorite,
    onTap: onOpen,
  );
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
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: JovxColors.lightGray, borderRadius: BorderRadius.circular(99)))),
            const SizedBox(height: 18),
            const Text(JovxStoreStrings.filterTitle, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: JovxColors.ink)),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  key: const Key('store-filter-in-stock'),
                  label: const Text(JovxStoreStrings.inStockOnly),
                  avatar: const Icon(Icons.check_circle_outline_rounded, size: 17),
                  selected: value.inStockOnly,
                  onSelected: (v) => setState(() => value = value.copyWith(inStockOnly: v)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(JovxStoreStrings.orderTitle, style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            for (final (order, label) in const [
              (StoreOrder.recommended, JovxStoreStrings.orderRecommended),
              (StoreOrder.biggestDiscount, JovxStoreStrings.orderBiggestDiscount),
              (StoreOrder.lowestPrice, JovxStoreStrings.orderLowestPrice),
              (StoreOrder.name, JovxStoreStrings.orderName),
            ])
              _SortTile(
                label: label,
                value: order,
                group: value.order,
                onChanged: (v) => setState(() => value = value.copyWith(order: v)),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => value = const StoreFilterState()),
                    child: const Text(JovxStoreStrings.clearAll),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, value),
                    child: const Text(JovxStoreStrings.showResults),
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _SortTile extends StatelessWidget {
  final String label;
  final StoreOrder value;
  final StoreOrder group;
  final ValueChanged<StoreOrder> onChanged;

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


