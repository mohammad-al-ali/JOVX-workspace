import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_partner_products_strings.dart';
import '../../../core/localization/jovx_store_strings.dart';
import '../../store/domain/store_catalog.dart';
import '../../store/presentation/product_navigation.dart';
import '../../store/presentation/store_grid_layout.dart';
import '../../store/presentation/store_modern_widgets.dart';
import '../../store/presentation/store_products_controller.dart';
import '../../store/presentation/store_screen_widgets.dart';

/// The products tab of a partner's page, as slivers: the partner's products
/// from the server, a page at a time, on the Store's cards.
///
/// The server searches, filters and orders. The page owns the scroll view and
/// asks [store] for the next page near the end of the list. A product is
/// bought at the partner's own sale point, so a tap opens its details sheet with
/// «احصل عليه» only: the member is already in that store.
class PartnerProductsSection extends StatefulWidget {
  final StoreProductsController store;

  /// The app's controller: the member's position for the product's page.
  final JovxController controller;
  final String partnerName;
  final Color accent;
  final Color accentSoft;

  const PartnerProductsSection({
    super.key,
    required this.store,
    required this.controller,
    required this.partnerName,
    required this.accent,
    required this.accentSoft,
  });

  @override
  State<PartnerProductsSection> createState() => _PartnerProductsSectionState();
}

class _PartnerProductsSectionState extends State<PartnerProductsSection> {
  static const _searchPause = Duration(milliseconds: 450);

  // The tab can be left and opened again: the field shows the search kept.
  late final search = TextEditingController(text: widget.store.query.text);
  Timer? searchDebounce;

  StoreProductsController get store => widget.store;

  @override
  void dispose() {
    searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    setState(() {}); // The clear button follows the text.
    searchDebounce?.cancel();
    if (value.trim().isEmpty) {
      unawaited(store.show(store.query.withText('')));
      return;
    }
    searchDebounce = Timer(
      _searchPause,
      () => unawaited(store.show(store.query.withText(value))),
    );
  }

  Future<void> _openFilters() async {
    final query = store.query;
    final picked = await showStoreFilterSheet(
      context,
      initial: StoreFilterState(
        inStockOnly: query.inStockOnly,
        order: query.order,
      ),
    );
    if (picked == null || !mounted) return;
    unawaited(
      store.show(
        store.query.withFilters(
          inStockOnly: picked.inStockOnly,
          order: picked.order,
        ),
      ),
    );
  }

  void _clearSearchAndFilters() {
    searchDebounce?.cancel();
    setState(search.clear);
    unawaited(store.show(const StoreQuery()));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final products = store.products;
      final query = store.query;
      final total = store.total;

      final top = <Widget>[
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: widget.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.storefront_rounded,
                color: widget.accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    JovxPartnerProductsStrings.storeOf(widget.partnerName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: JovxColors.evergreen,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (total != null && total > 0 && !query.narrowed) ...[
                    const SizedBox(height: 2),
                    Text(
                      JovxPartnerProductsStrings.count(total),
                      key: const Key('partner-products-count'),
                      style: const TextStyle(
                        color: JovxColors.gray,
                        fontSize: 10.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        JovxStoreSearchBar(
          controller: search,
          onChanged: _onSearch,
          filterCount:
              (query.inStockOnly ? 1 : 0) +
              (query.order == StoreOrder.recommended ? 0 : 1),
          onFilter: _openFilters,
        ),
        if (store.waitingForFirstPage) ...[
          const SizedBox(height: 16),
          const JovxStoreSkeletonGrid(),
        ] else if (products.isEmpty && store.failed) ...[
          const SizedBox(height: 16),
          StoreMessageCard(
            icon: Icons.cloud_off_outlined,
            title: JovxPartnerProductsStrings.loadFailedTitle,
            body: JovxStoreStrings.loadFailedBody,
            action: JovxStoreStrings.retry,
            onPressed: store.loadMore,
          ),
        ] else if (products.isEmpty) ...[
          const SizedBox(height: 16),
          StoreMessageCard(
            icon: Icons.search_off,
            title: JovxStoreStrings.noResultsTitle,
            body: JovxPartnerProductsStrings.noResultsBody,
            action: JovxStoreStrings.clearSearchAndFilters,
            onPressed: _clearSearchAndFilters,
          ),
        ] else
          const SizedBox(height: 12),
      ];

      return SliverMainAxisGroup(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverList(delegate: SliverChildListDelegate(top)),
          ),
          if (products.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) => SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => JovxStoreProductCard(
                      product: products[index],
                      onOpen: () => showProductSheetInStore(
                        context,
                        products[index],
                        controller: widget.controller,
                      ),
                    ),
                    childCount: products.length,
                  ),
                  gridDelegate: storeProductGridDelegate(
                    context,
                    constraints.crossAxisExtent,
                  ),
                ),
              ),
            ),
          if (products.isNotEmpty && (store.loading || store.failed))
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: store.failed
                      ? TextButton.icon(
                          key: const Key('partner-products-more-retry'),
                          onPressed: store.loadMore,
                          icon: const Icon(Icons.refresh),
                          label: const Text(JovxStoreStrings.moreFailed),
                        )
                      : const SizedBox.square(
                          key: Key('partner-products-more-loading'),
                          dimension: 26,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
