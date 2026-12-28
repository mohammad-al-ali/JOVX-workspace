import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/platform/admin_media_picker.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_filter_sheet.dart';
import '../../../widgets/admin_search_row.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/points_store.dart';
import 'points_store_strings.dart';
import 'points_store_widgets.dart';
import 'product_card.dart';
import 'product_editor_screen.dart';
import 'products_controller.dart';

/// «المنتجات»: every product, hidden and sold-out ones included.
class ProductsSection extends StatefulWidget {
  final PointsStoreRepository repository;

  /// Picks the picture file; tests pass their own.
  final Future<String?> Function() pickImage;

  const ProductsSection({
    super.key,
    required this.repository,
    this.pickImage = AdminMediaPicker.pickProductImage,
  });

  @override
  State<ProductsSection> createState() => ProductsSectionState();
}

class ProductsSectionState extends State<ProductsSection> {
  late final ProductsController controller = ProductsController(
    widget.repository,
  )..load();

  final search = TextEditingController();
  Timer? _debounce;

  Future<void> refresh() => controller.load();

  @override
  void dispose() {
    _debounce?.cancel();
    search.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> _open([RewardProduct? product]) async {
    final saved = await Navigator.of(context).push<RewardProduct>(
      MaterialPageRoute(
        builder: (_) => ProductEditorScreen(
          repository: widget.repository,
          product: product,
          pickImage: widget.pickImage,
        ),
      ),
    );
    if (saved != null) controller.replace(saved);
  }

  Future<void> _publish(RewardProduct product, bool value) async {
    final failure = await controller.setPublished(product, value);
    if (!mounted || failure == PointsStoreFailure.ignored) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (failure == null) {
      showAdminSnack(context, PointsStoreStrings.visibilitySaved);
    } else {
      showAdminSnack(context, PointsStoreStrings.failure(failure), error: true);
    }
  }

  void _searchChanged(String text) {
    // The clear button of the box follows its text.
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) controller.setSearch(text);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    setState(search.clear);
    controller.setSearch('');
  }

  Future<void> _chooseFilter() async {
    final chosen = await showAdminFilterSheet<RewardVisibility?>(
      context,
      title: PointsStoreStrings.filterProducts,
      current: controller.visibility,
      options: const [
        (
          value: null,
          label: PointsStoreStrings.filterAll,
          key: Key('reward-visibility-all'),
        ),
        (
          value: RewardVisibility.published,
          label: PointsStoreStrings.published,
          key: Key('reward-visibility-published'),
        ),
        (
          value: RewardVisibility.hidden,
          label: PointsStoreStrings.hidden,
          key: Key('reward-visibility-hidden'),
        ),
      ],
    );
    if (chosen != null && mounted) await controller.setVisibility(chosen.value);
  }

  /// Two cards a row, both as tall as the taller one.
  Widget _row(List<RewardProduct> pair) => Padding(
    padding: const EdgeInsets.only(bottom: AdminSpace.sm),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < 2; i++) ...[
            if (i > 0) const SizedBox(width: AdminSpace.sm),
            Expanded(
              child: i < pair.length
                  ? ProductCard(
                      product: pair[i],
                      enabled: !controller.busy,
                      onEdit: () => _open(pair[i]),
                      onPublishChanged: (value) => _publish(pair[i], value),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final visibility = controller.visibility;
      final items = controller.items;
      final asked = controller.search.isNotEmpty || visibility != null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: AdminSearchRow(
              controller: search,
              hintText: PointsStoreStrings.searchProducts,
              clearTooltip: PointsStoreStrings.clearSearch,
              filterTooltip: PointsStoreStrings.filterTooltip,
              onChanged: _searchChanged,
              onClear: _clearSearch,
              filterCount: visibility == null ? 0 : 1,
              onFilter: _chooseFilter,
              toolsTooltip: PointsStoreStrings.addProduct,
              toolsIcon: Icons.add_rounded,
              onTools: () => _open(),
            ),
          ),
          if (visibility != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: InputChip(
                  label: Text(
                    visibility == RewardVisibility.published
                        ? PointsStoreStrings.published
                        : PointsStoreStrings.hidden,
                  ),
                  onDeleted: () => controller.setVisibility(null),
                ),
              ),
            ),
          if (controller.busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: PointsStoreStateView(
              loading: controller.loading,
              failed: controller.failed,
              failure: controller.failure,
              empty: items.isEmpty,
              emptyText: asked
                  ? PointsStoreStrings.productsNoMatch
                  : PointsStoreStrings.productsEmpty,
              onRetry: () => controller.load(),
              builder: () => RefreshIndicator(
                onRefresh: controller.load,
                child: ListView(
                  key: const Key('reward-products-list'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  children: [
                    for (var i = 0; i < items.length; i += 2)
                      _row(items.sublist(i, i + 2 > items.length ? i + 1 : i + 2)),
                    PointsStoreLoadMore(
                      visible: controller.hasMore || controller.loadingMore,
                      loading: controller.loadingMore,
                      onPressed: controller.loadMore,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
