import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_filter_sheet.dart';
import '../../../widgets/admin_search_row.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/product_review.dart';
import '../product_review_providers.dart';
import 'product_reason_dialog.dart';
import 'product_review_card.dart';
import 'product_review_controller.dart';
import 'product_review_strings.dart';

/// Where an administrator approves, refuses or hides the products partners submitted.
class ProductReviewScreen extends ConsumerStatefulWidget {
  const ProductReviewScreen({super.key, this.repository});

  /// Replaces the server, in tests.
  final ProductReviewRepository? repository;

  @override
  ConsumerState<ProductReviewScreen> createState() => _ProductReviewScreenState();
}

class _ProductReviewScreenState extends ConsumerState<ProductReviewScreen> {
  late final ProductReviewController controller;

  @override
  void initState() {
    super.initState();
    controller = ProductReviewController(widget.repository ?? ref.read(productReviewRepositoryProvider))
      ..load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _approve(ReviewProduct product) async {
    final confirmed = await confirmAdmin(
      context,
      title: ProductReviewStrings.approveTitle,
      body: ProductReviewStrings.approveBody(product.name),
      confirm: ProductReviewStrings.confirmApprove,
    );
    if (!confirmed || !mounted) return;
    _say(await controller.approve(product), ProductReviewStrings.approved);
  }

  Future<String?> _askReason(String title, String body, String confirm) => showDialog<String>(
    context: context,
    builder: (_) => ProductReasonDialog(title: title, body: body, confirm: confirm),
  );

  Future<void> _reject(ReviewProduct product) async {
    final reason = await _askReason(
      ProductReviewStrings.rejectTitle,
      ProductReviewStrings.rejectBody(product.name),
      ProductReviewStrings.confirmReject,
    );
    if (reason == null || !mounted) return;
    _say(await controller.reject(product, reason), ProductReviewStrings.rejected);
  }

  Future<void> _hide(ReviewProduct product) async {
    final reason = await _askReason(
      ProductReviewStrings.hideTitle,
      ProductReviewStrings.hideBody(product.name),
      ProductReviewStrings.confirmHide,
    );
    if (reason == null || !mounted) return;
    _say(await controller.hide(product, reason), ProductReviewStrings.hidden);
  }

  Future<void> _chooseFilter() async {
    final chosen = await showAdminFilterSheet<ProductReviewStatus>(
      context,
      title: ProductReviewStrings.filterTitle,
      options: [
        for (final status in ProductReviewStatus.values)
          (
            value: status,
            label: ProductReviewStrings.status(status),
            key: ValueKey('product-filter-${status.name}'),
          ),
      ],
      current: controller.status,
    );
    if (chosen != null && mounted) controller.show(chosen.value);
  }

  void _say(ProductReviewFailure? failure, String done) {
    if (!mounted) return;
    showAdminSnack(
      context,
      failure == null ? done : ProductReviewStrings.decideFailure(failure),
      error: failure != null,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ProductReviewStrings.title)),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AdminSpace.md,
              AdminSpace.xs,
              AdminSpace.md,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: controller.status == ProductReviewStatus.pending
                        ? Text(
                            ProductReviewStrings.status(controller.status),
                            style: Theme.of(context).textTheme.titleSmall,
                          )
                        : InputChip(
                            label: Text(
                              ProductReviewStrings.status(controller.status),
                            ),
                            onDeleted: () =>
                                controller.show(ProductReviewStatus.pending),
                          ),
                  ),
                ),
                AdminFilterButton(
                  tooltip: ProductReviewStrings.filterTitle,
                  onTap: _chooseFilter,
                  count: controller.status == ProductReviewStatus.pending
                      ? 0
                      : 1,
                ),
              ],
            ),
          ),
          Expanded(child: _content()),
        ],
      ),
    ),
  );

  Widget _content() {
    final items = controller.items;
    final failure = controller.loadFailure;
    if (controller.loading && items.isEmpty) return const Center(child: CircularProgressIndicator());
    final error = failure == null
        ? null
        : Column(
            children: [
              Text(ProductReviewStrings.loadFailure(failure), textAlign: TextAlign.center),
              const SizedBox(height: AdminSpace.xs),
              FilledButton(
                key: const Key('product-review-retry'),
                onPressed: controller.load,
                child: const Text(ProductReviewStrings.retry),
              ),
              const SizedBox(height: AdminSpace.sm),
            ],
          );
    if (error != null && items.isEmpty) {
      return Center(child: SingleChildScrollView(padding: const EdgeInsets.all(AdminSpace.lg), child: error));
    }
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AdminSpace.md),
        itemCount: items.isEmpty ? 1 : items.length + 1,
        itemBuilder: (context, index) {
          // The first row is the error of a refresh that failed, above what was read before.
          if (items.isEmpty) return EmptyState(ProductReviewStrings.empty(controller.status));
          if (index == 0) return error ?? const SizedBox.shrink();
          final product = items[index - 1];
          return Padding(
            key: ValueKey('product-${product.id}'),
            padding: const EdgeInsets.only(bottom: AdminSpace.sm),
            child: ProductReviewCard(
              product: product,
              busy: controller.busy.contains(product.id),
              onApprove: () => _approve(product),
              onReject: () => _reject(product),
              onHide: () => _hide(product),
            ),
          );
        },
      ),
    );
  }
}
