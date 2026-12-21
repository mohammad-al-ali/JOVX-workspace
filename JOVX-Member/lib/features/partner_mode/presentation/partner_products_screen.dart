import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_catalog_strings.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import '../../../core/widgets/jovx_brand_stats.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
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

/// The products tab: the store's products with the server's review state, and the
/// partner's actions on each (edit, stock, show or hide, delete).
class PartnerProductsScreen extends StatelessWidget {
  const PartnerProductsScreen({super.key, required this.controller, this.pickImage});

  final PartnerCatalogController controller;

  /// Picks a prepared image file on the phone; tests replace it.
  final PartnerPickImage? pickImage;

  Future<void> _guard(BuildContext context, Future<void> Function() action, String done) async {
    try {
      await action();
      if (context.mounted) showJovxSnack(context, done);
    } catch (e) {
      if (context.mounted) showJovxSnack(context, partnerCatalogErrorText(e));
    }
  }

  Future<void> _form(BuildContext context, [PartnerProduct? product]) async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerProductFormScreen(controller: controller, product: product, pickImage: pickImage),
        ),
      ),
    );
    if (message != null && context.mounted) showJovxSnack(context, message);
  }

  Future<void> _stock(BuildContext context, PartnerProduct p) async {
    final value = await showDialog<int>(
      context: context,
      builder: (_) => Directionality(textDirection: TextDirection.rtl, child: _StockDialog(initial: p.stock ?? 0)),
    );
    if (value == null || !context.mounted) return;
    await _guard(context, () => controller.setStock(p.id, value), JovxPartnerCatalogStrings.stockSaved);
  }

  Future<void> _delete(BuildContext context, PartnerProduct p) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(JovxPartnerCatalogStrings.deleteTitle),
          content: Text(JovxPartnerCatalogStrings.deleteBody(p.name)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text(JovxPartnerCatalogStrings.cancel)),
            FilledButton(
              key: const Key('delete-confirm'),
              style: FilledButton.styleFrom(backgroundColor: JovxColors.error),
              onPressed: () => Navigator.pop(c, true),
              child: const Text(JovxPartnerCatalogStrings.delete),
            ),
          ],
        ),
      ),
    );
    if (yes != true || !context.mounted) return;
    await _guard(context, () => controller.delete(p.id), JovxPartnerCatalogStrings.deleted);
  }

  void _action(BuildContext context, PartnerProduct p, String action) {
    switch (action) {
      case 'edit':
        _form(context, p);
      case 'stock':
        _stock(context, p);
      case 'publish':
        _guard(
          context,
          () => controller.setPublished(p.id, !p.published),
          p.published ? JovxPartnerCatalogStrings.nowHidden : JovxPartnerCatalogStrings.nowShown,
        );
      case 'delete':
        _delete(context, p);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final section = controller.data;
      final data = section.value;
      final store = data?.store;
      return JovxBarOverGreen(
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              JovxBrandTopPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const JovxBrandLabel(JovxPartnerCatalogStrings.title),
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
                        onPressed: () => _form(context),
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text(JovxPartnerCatalogStrings.add),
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
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: data == null
                    ? (section.failed
                          ? JovxErrorState(message: _failureText(section.failure!), onRetry: controller.load)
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
                            const JovxEmptyState(icon: Icons.storefront_outlined, title: JovxPartnerCatalogStrings.noStore)
                          else if (data.products.isEmpty)
                            const JovxEmptyState(
                              icon: Icons.inventory_2_outlined,
                              title: JovxPartnerCatalogStrings.empty,
                              subtitle: JovxPartnerCatalogStrings.emptyHint,
                            )
                          else
                            for (final p in data.products)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _ProductCard(product: p, onAction: (a) => _action(context, p, a)),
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

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onAction});
  final PartnerProduct product;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final state = [
      if (p.review == PartnerReviewStatus.approved)
        p.published ? JovxPartnerCatalogStrings.shown : JovxPartnerCatalogStrings.hiddenByYou,
      if (p.stockTracked) p.outOfStock ? JovxPartnerCatalogStrings.outOfStock : JovxPartnerCatalogStrings.stock(p.stock ?? 0),
    ].join(' · ');
    return Container(
      key: ValueKey('product-${p.id}'),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 4, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: JovxColors.lightGray),
        boxShadow: JovxShadows.soft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox.square(
              dimension: 64,
              child: p.images.isEmpty
                  ? const ColoredBox(
                      color: JovxColors.mintSoft,
                      child: Icon(Icons.image_outlined, color: JovxColors.emerald),
                    )
                  : JovxCachedNetworkImage(url: p.images.first.url, fit: BoxFit.cover, width: 64, height: 64),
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
                  style: JovxTypography.label.copyWith(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  '${JovxCurrency.format(p.price)} ${JovxPartnerCatalogStrings.currency} · '
                  '${JovxPartnerCatalogStrings.memberPrice(JovxCurrency.format(p.memberPrice))} · '
                  '${JovxPartnerCatalogStrings.points(JovxCurrency.format(p.points))}',
                  style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    JovxStatusPill(
                      label: JovxPartnerCatalogStrings.review[p.review.name]!,
                      kind: switch (p.review) {
                        PartnerReviewStatus.approved => JovxStatusKind.success,
                        PartnerReviewStatus.pending => JovxStatusKind.gold,
                        PartnerReviewStatus.rejected || PartnerReviewStatus.hidden => JovxStatusKind.danger,
                      },
                      fontSize: 11,
                    ),
                    if (state.isNotEmpty)
                      Text(
                        state,
                        key: ValueKey('product-state-${p.id}'),
                        style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                      ),
                  ],
                ),
                if (p.reviewReason.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      JovxPartnerCatalogStrings.reason(p.reviewReason),
                      style: JovxTypography.caption.copyWith(color: JovxColors.error),
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            key: ValueKey('product-menu-${p.id}'),
            onSelected: onAction,
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text(JovxPartnerCatalogStrings.edit)),
              if (p.stockTracked) const PopupMenuItem(value: 'stock', child: Text(JovxPartnerCatalogStrings.editStock)),
              if (p.review == PartnerReviewStatus.approved)
                PopupMenuItem(
                  value: 'publish',
                  child: Text(p.published ? JovxPartnerCatalogStrings.hide : JovxPartnerCatalogStrings.show),
                ),
              const PopupMenuItem(value: 'delete', child: Text(JovxPartnerCatalogStrings.delete)),
            ],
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

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(JovxPartnerCatalogStrings.stockTitle),
    content: TextField(
      key: const Key('stock-field'),
      controller: _field,
      autofocus: true,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textDirection: TextDirection.ltr,
      decoration: const InputDecoration(helperText: JovxPartnerCatalogStrings.stockHelp, helperMaxLines: 2),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text(JovxPartnerCatalogStrings.cancel)),
      FilledButton(
        key: const Key('stock-save'),
        onPressed: () {
          final n = int.tryParse(_field.text.trim());
          if (n != null && n <= 1000000) Navigator.pop(context, n);
        },
        child: const Text(JovxPartnerCatalogStrings.save),
      ),
    ],
  );
}
