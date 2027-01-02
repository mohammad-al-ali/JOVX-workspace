import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_free_lines.dart';
import 'partner_invoice_lines.dart';
import 'partner_sell_controller.dart';

/// Filling the invoice: a search that stays in place, and the store's products in one list
/// with the chosen ones on top. A seller who may not sell products only adds free amounts.
class PartnerInvoicePicker extends StatefulWidget {
  const PartnerInvoicePicker({super.key, required this.controller, required this.header});

  final PartnerInvoiceController controller;
  final Widget header;

  @override
  State<PartnerInvoicePicker> createState() => _PartnerInvoicePickerState();
}

class _PartnerInvoicePickerState extends State<PartnerInvoicePicker> {
  late final _search = TextEditingController(text: widget.controller.query);
  late final _searchFocus = FocusNode()..addListener(_selectOldSearch);

  PartnerInvoiceController get _c => widget.controller;

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Coming back to the search is looking for the next product: typing replaces the old text.
  void _selectOldSearch() {
    if (!_searchFocus.hasFocus || _search.text.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _search.selection = TextSelection(baseOffset: 0, extentOffset: _search.text.length);
    });
  }

  void _clear() {
    _search.clear();
    _c.search('');
  }

  @override
  Widget build(BuildContext context) {
    if (!_c.canSellProducts) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          widget.header,
          const SizedBox(height: 14),
          if (_c.canSellFree) PartnerFreeLines(controller: _c),
        ],
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              widget.header,
              const SizedBox(height: 10),
              _searchRow(context),
              const SizedBox(height: 8),
              _hint,
            ],
          ),
        ),
        Expanded(child: _list()),
      ],
    );
  }

  Widget _searchRow(BuildContext context) => Row(
    children: [
      Expanded(
        child: TextField(
          key: const Key('invoice-search'),
          controller: _search,
          focusNode: _searchFocus,
          onChanged: _c.search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: JovxPartnerSalesStrings.searchHint,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _c.query.isEmpty
                ? null
                : IconButton(
                    key: const Key('invoice-search-clear'),
                    tooltip: JovxPartnerSalesStrings.clearSearch,
                    onPressed: _clear,
                    icon: const Icon(Icons.close),
                  ),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
          ),
        ),
      ),
      if (_c.canSellFree) ...[
        const SizedBox(width: 8),
        OutlinedButton.icon(
          key: const Key('free-add'),
          onPressed: _c.submitting ? null : () => addPartnerFreeLine(context, _c),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          icon: const Icon(Icons.add, size: 20),
          label: Text(JovxPartnerSalesStrings.freeButton),
        ),
      ],
    ],
  );

  Widget get _hint => Text(
    _c.canEditPrices ? JovxPartnerSalesStrings.tapHintEdit : JovxPartnerSalesStrings.tapHint,
    style: JovxTypography.caption.copyWith(color: JovxColors.gray),
  );

  Widget _list() {
    const padding = EdgeInsets.fromLTRB(16, 4, 16, 16);
    final products = _c.products;
    if (products == null) {
      return ListView(
        padding: padding,
        children: [
          _c.productsError != null
              ? JovxErrorState(message: _c.productsError!, onRetry: _c.loadProducts)
              : const JovxSkeletonBar(height: 140, radius: 18),
        ],
      );
    }
    final searching = _c.query.trim().isNotEmpty;
    final visible = _c.visibleProducts;
    final gone = searching ? const <PartnerCartLine>[] : _c.unavailable;
    final free = searching ? 0 : _c.freeLines.length;
    final rows = gone.length + free + visible.length;
    if (rows == 0) {
      return ListView(
        padding: padding,
        children: [_Empty(products.isEmpty ? JovxPartnerSalesStrings.noProducts : JovxPartnerSalesStrings.noMatch)],
      );
    }
    return ListView.builder(
      key: const Key('invoice-products'),
      padding: padding,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: rows,
      findChildIndexCallback: (key) {
        final at = visible.indexWhere((p) => ValueKey(p.id) == key);
        return at < 0 ? null : gone.length + free + at;
      },
      itemBuilder: (_, i) {
        if (i < gone.length) return _UnavailableTile(line: gone[i]);
        if (i < gone.length + free) return PartnerFreeLineTile(controller: _c, index: i - gone.length);
        final product = visible[i - gone.length - free];
        return _Settling(
          key: ValueKey(product.id),
          index: i,
          query: _c.query,
          child: PartnerInvoiceProductTile(product: product, controller: _c),
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('invoice-empty'),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
    child: Text(text, style: JovxTypography.body),
  );
}

/// Asked for, but not offered any more.
class _UnavailableTile extends StatelessWidget {
  const _UnavailableTile({required this.line});
  final PartnerCartLine line;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('gone-${line.productId}'),
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(color: JovxColors.lightGray, borderRadius: BorderRadius.circular(JovxRadii.md)),
    child: Row(
      children: [
        Expanded(
          child: Text(line.name, style: JovxTypography.label.copyWith(color: JovxColors.gray)),
        ),
        Text(JovxPartnerSalesStrings.unavailable, style: JovxTypography.caption.copyWith(color: JovxColors.error)),
      ],
    ),
  );
}

/// Glides a product to its new place when the list is put in order, so the seller sees
/// where it went.
class _Settling extends StatefulWidget {
  const _Settling({super.key, required this.index, required this.query, required this.child});
  final int index;

  /// Typing reorders nothing: only a new order of the same list glides.
  final String query;
  final Widget child;

  @override
  State<_Settling> createState() => _SettlingState();
}

class _SettlingState extends State<_Settling> with SingleTickerProviderStateMixin {
  late final _move = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);
  double _from = 0;

  @override
  void didUpdateWidget(_Settling old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index || old.query != widget.query) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _from = (old.index - widget.index).clamp(-1, 1).toDouble();
    _move.forward(from: 0);
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _move,
    builder: (_, child) => FractionalTranslation(
      translation: Offset(0, _from * (1 - Curves.easeOut.transform(_move.value))),
      child: child,
    ),
    child: widget.child,
  );
}
