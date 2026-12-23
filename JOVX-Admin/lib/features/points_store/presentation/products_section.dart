import 'package:flutter/material.dart';

import '../../../core/platform/admin_media_picker.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/points_store.dart';
import 'points_store_strings.dart';
import 'points_store_widgets.dart';
import 'product_editor_screen.dart';
import 'product_tile.dart';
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

  Future<void> refresh() => controller.load();

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 0),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: OutlinedButton.icon(
              key: const Key('reward-product-add'),
              onPressed: () => _open(),
              icon: const Icon(Icons.add),
              label: const Text(PointsStoreStrings.addProduct),
            ),
          ),
        ),
        if (controller.busy) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: PointsStoreStateView(
            loading: controller.loading,
            failed: controller.failed,
            failure: controller.failure,
            empty: controller.items.isEmpty,
            emptyText: PointsStoreStrings.productsEmpty,
            onRetry: () => controller.load(),
            builder: () => RefreshIndicator(
              onRefresh: controller.load,
              child: ListView(
                key: const Key('reward-products-list'),
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                children: [
                  for (final product in controller.items)
                    ProductTile(
                      product: product,
                      enabled: !controller.busy,
                      onEdit: () => _open(product),
                      onPublishChanged: (value) => _publish(product, value),
                    ),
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
    ),
  );
}
