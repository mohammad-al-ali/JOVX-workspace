import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/localization/jovx_partner_catalog_strings.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import '../../../core/widgets/jovx_brand_stats.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_filter.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/partner_catalog_repository.dart';
import 'partner_catalog_controller.dart';
import 'partner_home_controller.dart';
import 'partner_product_form_screen.dart';

String _failureText(PartnerHomeFailure failure) => switch (failure) {
  PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
  PartnerHomeFailure.forbidden => JovxPartnerHomeStrings.forbidden,
  PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
  PartnerHomeFailure.other => JovxPartnerCatalogStrings.loadFailed,
};

extension on PartnerProduct {
  /// What customers see: approved, switched on by the partner, and in stock.
  bool get isShownToMembers =>
      review == PartnerReviewStatus.approved && published && !outOfStock;
}

/// How the list is narrowed; every product falls in exactly one of the three groups.
enum PartnerProductFilter {
  all,
  shown,
  pending,
  notShown;

  bool matches(PartnerProduct p) => switch (this) {
    all => true,
    shown => p.isShownToMembers,
    pending => p.review == PartnerReviewStatus.pending,
    notShown => !p.isShownToMembers && p.review != PartnerReviewStatus.pending,
  };

  String get label => switch (this) {
    all => JovxPartnerCatalogStrings.filterAll,
    shown => JovxPartnerCatalogStrings.filterShown,
    pending => JovxPartnerCatalogStrings.filterPending,
    notShown => JovxPartnerCatalogStrings.filterNotShown,
  };
}

/// The products tab: the store's products with the server's review state, and the
/// partner's actions on each (edit, stock, show or hide, delete).
class PartnerProductsScreen extends StatefulWidget {
  const PartnerProductsScreen({
    super.key,
    required this.controller,
    this.pickImage,
  });

  final PartnerCatalogController controller;

  /// Picks a prepared image file on the phone; tests replace it.
  final PartnerPickImage? pickImage;

  @override
  State<PartnerProductsScreen> createState() => _PartnerProductsScreenState();
}

class _PartnerProductsScreenState extends State<PartnerProductsScreen> {
  PartnerProductFilter _filter = PartnerProductFilter.all;

  PartnerCatalogController get controller => widget.controller;

  Future<void> _guard(Future<void> Function() action, String done) async {
    try {
      await action();
      if (mounted) showJovxSnack(context, done);
    } catch (e) {
      if (mounted) showJovxSnack(context, partnerCatalogErrorText(e));
    }
  }

  Future<void> _form([PartnerProduct? product]) async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerProductFormScreen(
            controller: controller,
            product: product,
            pickImage: widget.pickImage,
          ),
        ),
      ),
    );
    if (message != null && mounted) showJovxSnack(context, message);
  }

  Future<void> _stock(PartnerProduct p) async {
    final value = await showDialog<int>(
      context: context,
      builder: (_) => Directionality(
        textDirection: jovxTextDirection,
        child: _StockDialog(initial: p.stock ?? 0),
      ),
    );
    if (value == null || !mounted) return;
    await _guard(
      () => controller.setStock(p.id, value),
      JovxPartnerCatalogStrings.stockSaved,
    );
  }

  Future<void> _delete(PartnerProduct p) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: jovxTextDirection,
        child: AlertDialog(
          title: Text(JovxPartnerCatalogStrings.deleteTitle),
          content: Text(JovxPartnerCatalogStrings.deleteBody(p.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(JovxPartnerCatalogStrings.cancel),
            ),
            FilledButton(
              key: const Key('delete-confirm'),
              style: FilledButton.styleFrom(backgroundColor: JovxColors.error),
              onPressed: () => Navigator.pop(c, true),
              child: Text(JovxPartnerCatalogStrings.delete),
            ),
          ],
        ),
      ),
    );
    if (yes != true || !mounted) return;
    await _guard(
      () => controller.delete(p.id),
      JovxPartnerCatalogStrings.deleted,
    );
  }

  void _togglePublished(PartnerProduct p) => _guard(
    () => controller.setPublished(p.id, !p.published),
    p.published
        ? JovxPartnerCatalogStrings.nowHidden
        : JovxPartnerCatalogStrings.nowShown,
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final section = controller.data;
      final data = section.value;
      final store = data?.store;
      final products = data?.products ?? const <PartnerProduct>[];
      final visible = [
        for (final p in products)
          if (_filter.matches(p)) p,
      ];
      return JovxBarOverGreen(
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              JovxBrandTopPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    JovxBrandLabel(JovxPartnerCatalogStrings.title),
                    const SizedBox(height: 6),
                    if (data != null)
                      JovxBrandAmount(
                        key: const Key('products-count'),
                        value: '${data.products.length}',
                        unit: store?.name ?? '',
                        size: 44,
                      )
                    else
                      const JovxSkeletonBar(height: 48, radius: 12),
                    if (store != null) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const Key('product-add'),
                        onPressed: _form,
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: Text(JovxPartnerCatalogStrings.add),
                        style: FilledButton.styleFrom(
                          backgroundColor: JovxColors.brandGold,
                          foregroundColor: JovxColors.evergreen,
                          minimumSize: const Size.fromHeight(46),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (store != null && products.isNotEmpty) ...[
                const SizedBox(height: 14),
                _FilterBar(
                  selected: _filter,
                  products: products,
                  onSelected: (f) => setState(() => _filter = f),
                ),
              ],
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: data == null
                    ? (section.failed
                          ? JovxErrorState(
                              message: _failureText(section.failure!),
                              onRetry: controller.load,
                            )
                          : const JovxSkeletonBar(height: 160, radius: 18))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (section.failed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: JovxErrorState(
                                message: _failureText(section.failure!),
                                onRetry: controller.load,
                                layout: JovxErrorLayout.banner,
                              ),
                            ),
                          if (store == null)
                            JovxEmptyState(
                              icon: Icons.storefront_outlined,
                              title: JovxPartnerCatalogStrings.noStore,
                            )
                          else if (data.products.isEmpty)
                            JovxEmptyState(
                              icon: Icons.inventory_2_outlined,
                              title: JovxPartnerCatalogStrings.empty,
                              subtitle: JovxPartnerCatalogStrings.emptyHint,
                            )
                          else if (visible.isEmpty)
                            JovxEmptyState(
                              key: Key('products-filter-empty'),
                              icon: Icons.filter_list_off_rounded,
                              title: JovxPartnerCatalogStrings.emptyFilter,
                            )
                          else
                            for (final p in visible)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _ProductCard(
                                  product: p,
                                  onEdit: () => _form(p),
                                  onStock: () => _stock(p),
                                  onTogglePublished: () => _togglePublished(p),
                                  onDelete: () => _delete(p),
                                ),
                              ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The filter button of the list; its sheet counts each group, so the partner
/// sees at a glance what is live.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.selected,
    required this.products,
    required this.onSelected,
  });

  final PartnerProductFilter selected;
  final List<PartnerProduct> products;
  final ValueChanged<PartnerProductFilter> onSelected;

  String _label(PartnerProductFilter f) =>
      '${f.label} (${products.where(f.matches).length})';

  Future<void> _choose(BuildContext context) async {
    final chosen = await showJovxFilterSheet<PartnerProductFilter>(
      context,
      title: JovxPartnerCatalogStrings.filterTitle,
      current: selected,
      options: [
        for (final f in PartnerProductFilter.values)
          (
            value: f,
            label: _label(f),
            key: ValueKey('products-filter-${f.name}'),
          ),
      ],
    );
    if (chosen != null) onSelected(chosen.value);
  }

  @override
  Widget build(BuildContext context) {
    final on = selected != PartnerProductFilter.all;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: JovxFilterLine(
        chosen: on ? _label(selected) : null,
        onClear: () => onSelected(PartnerProductFilter.all),
        button: JovxFilterButton(
          key: const Key('products-filter'),
          tooltip: JovxPartnerCatalogStrings.filterTitle,
          count: on ? 1 : 0,
          onTap: () => _choose(context),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onStock,
    required this.onTogglePublished,
    required this.onDelete,
  });

  final PartnerProduct product;
  final VoidCallback onEdit;
  final VoidCallback onStock;
  final VoidCallback onTogglePublished;
  final VoidCallback onDelete;

  /// The one sentence that says what customers see of this product right now.
  (String, JovxStatusKind) get _state {
    final p = product;
    return switch (p.review) {
      PartnerReviewStatus.pending => (
        JovxPartnerCatalogStrings.review['pending']!,
        JovxStatusKind.gold,
      ),
      PartnerReviewStatus.rejected => (
        JovxPartnerCatalogStrings.review['rejected']!,
        JovxStatusKind.danger,
      ),
      PartnerReviewStatus.hidden => (
        JovxPartnerCatalogStrings.review['hidden']!,
        JovxStatusKind.danger,
      ),
      PartnerReviewStatus.approved =>
        !p.published
            ? (JovxPartnerCatalogStrings.hiddenByYou, JovxStatusKind.neutral)
            : p.outOfStock
            ? (
                JovxPartnerCatalogStrings.outOfStockState,
                JovxStatusKind.warning,
              )
            : (JovxPartnerCatalogStrings.shown, JovxStatusKind.success),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = product;
    final (stateLabel, stateKind) = _state;
    return Container(
      key: ValueKey('product-${p.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: JovxColors.lightGray),
        boxShadow: JovxShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 72,
                    child: p.images.isEmpty
                        ? const ColoredBox(
                            color: JovxColors.mintSoft,
                            child: Icon(
                              Icons.image_outlined,
                              color: JovxColors.emerald,
                            ),
                          )
                        : JovxCachedNetworkImage(
                            url: p.images.first.url,
                            fit: BoxFit.cover,
                            width: 72,
                            height: 72,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: JovxTypography.label.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${JovxCurrency.format(p.price)} ${JovxPartnerCatalogStrings.currency}',
                        style: JovxTypography.label.copyWith(
                          fontWeight: FontWeight.w800,
                          color: JovxColors.evergreen,
                        ),
                      ),
                      Text(
                        '${JovxPartnerCatalogStrings.memberPrice(JovxCurrency.format(p.memberPrice))} · '
                        '${JovxPartnerCatalogStrings.points(JovxCurrency.format(p.memberPoints))}',
                        style: JovxTypography.caption.copyWith(
                          color: JovxColors.gray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      KeyedSubtree(
                        key: ValueKey('product-state-${p.id}'),
                        child: JovxStatusPill(
                          label: stateLabel,
                          kind: stateKind,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (p.reviewReason.isNotEmpty && p.review.refused)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: JovxColors.errorSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                JovxPartnerCatalogStrings.reason(p.reviewReason),
                style: JovxTypography.caption.copyWith(color: JovxColors.error),
              ),
            ),
          const Divider(height: 1, color: JovxColors.lightGray),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton.icon(
                        key: ValueKey('product-edit-${p.id}'),
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(JovxPartnerCatalogStrings.edit),
                      ),
                      if (p.stockTracked)
                        TextButton.icon(
                          key: ValueKey('product-stock-${p.id}'),
                          onPressed: onStock,
                          icon: const Icon(
                            Icons.inventory_2_outlined,
                            size: 18,
                          ),
                          label: Text(
                            JovxPartnerCatalogStrings.stock(p.stock ?? 0),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            JovxPartnerCatalogStrings.unlimitedStock,
                            key: ValueKey('product-unlimited-${p.id}'),
                            style: JovxTypography.caption.copyWith(
                              color: JovxColors.gray,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (p.review == PartnerReviewStatus.approved)
                  Tooltip(
                    message: p.published
                        ? JovxPartnerCatalogStrings.hide
                        : JovxPartnerCatalogStrings.show,
                    child: Switch.adaptive(
                      key: ValueKey('product-publish-${p.id}'),
                      value: p.published,
                      onChanged: (_) => onTogglePublished(),
                      activeThumbColor: Colors.white,
                      activeTrackColor: JovxColors.emerald,
                    ),
                  ),
                PopupMenuButton<String>(
                  key: ValueKey('product-menu-${p.id}'),
                  onSelected: (_) => onDelete(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(JovxPartnerCatalogStrings.delete),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Owns its text controller, so it is disposed only after the dialog has left the tree.
class _StockDialog extends StatefulWidget {
  const _StockDialog({required this.initial});
  final int initial;

  @override
  State<_StockDialog> createState() => _StockDialogState();
}

class _StockDialogState extends State<_StockDialog> {
  late final _field = TextEditingController(text: '${widget.initial}');
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(JovxPartnerCatalogStrings.stockTitle),
    content: TextField(
      key: const Key('stock-field'),
      controller: _field,
      autofocus: true,
      keyboardType: TextInputType.number,
      inputFormatters: [const JovxDigitsInputFormatter(maxDigits: 7)],
      textDirection: TextDirection.ltr,
      onChanged: (_) => setState(() => _error = null),
      decoration: InputDecoration(
        errorText: _error,
        helperText: JovxPartnerCatalogStrings.stockHelp,
        helperMaxLines: 2,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(JovxPartnerCatalogStrings.cancel),
      ),
      FilledButton(
        key: const Key('stock-save'),
        onPressed: () {
          final n = int.tryParse(_field.text.trim());
          if (n != null && n <= JovxFieldRules.maxStock) {
            Navigator.pop(context, n);
          } else {
            setState(
              () => _error = n == null ? JovxFieldStrings.required : JovxFieldStrings.atMost(JovxFieldRules.maxStock),
            );
          }
        },
        child: Text(JovxPartnerCatalogStrings.save),
      ),
    ],
  );
}
