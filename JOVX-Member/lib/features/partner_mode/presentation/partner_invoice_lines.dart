import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_sell_controller.dart';

String partnerMoney(int v) => '${JovxCurrency.format(v)} ${JovxPartnerHomeStrings.currencyUnit}';

/// One product of the invoice: its picture, its price for the member and its quantity.
/// In the list ([total] false) it shows one piece's price, points and stock; in the
/// review it shows the line's total.
class PartnerInvoiceProductTile extends StatelessWidget {
  const PartnerInvoiceProductTile({super.key, required this.product, required this.controller, this.total = false});

  final PartnerSellableProduct product;
  final PartnerInvoiceController controller;
  final bool total;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final quantity = controller.quantities[p.id] ?? 0;
    final asked = controller.requested(p.id);
    final chosen = quantity > 0;
    void add() {
      HapticFeedback.selectionClick();
      controller.change(p, 1);
    }

    return PartnerInvoiceLineBox(
      chosen: chosen,
      checkKey: ValueKey('check-${p.id}'),
      onCheck: controller.submitting ? null : (chosen ? () => _drop(context, quantity) : add),
      addKey: ValueKey('add-${p.id}'),
      addLabel: JovxPartnerSalesStrings.addProduct(p.name),
      onAdd: controller.submitting ? null : add,
      picture: _Picture(url: p.imageUrl),
      title: p.name,
      details: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              partnerMoney(total ? p.memberPrice * quantity : p.memberPrice),
              style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
            ),
            if (!chosen && p.price != p.memberPrice)
              Text(
                partnerMoney(p.price),
                style: JovxTypography.caption.copyWith(color: JovxColors.gray, decoration: TextDecoration.lineThrough),
              ),
          ],
        ),
        if (total)
          Text(
            JovxPartnerSalesStrings.memberPrice(partnerMoney(p.memberPrice)),
            style: JovxTypography.caption.copyWith(color: JovxColors.gray),
          )
        // Once chosen, the quantity buttons take this room; running short still warns.
        else if (!chosen)
          Text.rich(
            TextSpan(
              children: [
                if (p.stock != null)
                  TextSpan(
                    text: p.outOfStock ? JovxPartnerSalesStrings.outOfStock : JovxPartnerSalesStrings.stock(p.stock!),
                    style: TextStyle(color: p.outOfStock ? JovxColors.error : null),
                  ),
                if (p.stock != null) const TextSpan(text: ' • '),
                TextSpan(text: JovxPartnerSalesStrings.pointsEach(JovxCurrency.format(p.points))),
              ],
            ),
            style: JovxTypography.caption.copyWith(color: JovxColors.gray),
          ),
        if (asked != null)
          Text(
            JovxPartnerSalesStrings.requested(asked),
            key: ValueKey('asked-${p.id}'),
            style: JovxTypography.caption.copyWith(color: JovxColors.success, fontWeight: FontWeight.w700),
          ),
        if (controller.aboveStock(p))
          Text(
            JovxPartnerSalesStrings.aboveStock,
            key: ValueKey('above-stock-${p.id}'),
            style: JovxTypography.caption.copyWith(color: JovxColors.error),
          ),
      ],
      trailing: chosen ? _Quantity(product: p, quantity: quantity, controller: controller) : null,
    );
  }

  /// Unchecks the product. Several pieces at once can be brought back.
  void _drop(BuildContext context, int quantity) {
    HapticFeedback.selectionClick();
    controller.setQuantity(product, 0);
    if (quantity < 2) return;
    showJovxSnack(
      context,
      JovxPartnerSalesStrings.removed(product.name),
      action: SnackBarAction(
        label: JovxPartnerSalesStrings.undo,
        onPressed: () => controller.setQuantity(product, quantity),
      ),
    );
  }
}

/// The frame every line of the invoice shares: a checked box and a green card say it is on
/// the invoice. Pressing the card adds one more; pressing the box puts the line on or off.
class PartnerInvoiceLineBox extends StatelessWidget {
  const PartnerInvoiceLineBox({
    super.key,
    required this.chosen,
    required this.picture,
    required this.title,
    required this.details,
    this.trailing,
    this.onAdd,
    this.addKey,
    this.addLabel,
    this.onCheck,
    this.checkKey,
  });

  final bool chosen;
  final Widget picture;
  final String title;
  final List<Widget> details;
  final Widget? trailing;
  final VoidCallback? onAdd;
  final Key? addKey;
  final String? addLabel;
  final VoidCallback? onCheck;
  final Key? checkKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: chosen ? JovxColors.successSoft : Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: chosen ? JovxColors.emerald : JovxColors.lightGray, width: chosen ? 1.5 : 1),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            _CheckBox(key: checkKey, checked: chosen, label: title, onPressed: onCheck),
            Expanded(
              child: Semantics(
                button: onAdd != null,
                onTapHint: addLabel,
                child: InkWell(
                  key: addKey,
                  borderRadius: BorderRadius.circular(JovxRadii.md),
                  onTap: onAdd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(0, 10, 6, 10),
                    child: Row(
                      children: [
                        picture,
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
                              ),
                              ...details,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    ),
  );
}

/// A small box in a large area, so a finger does not land on the card beside it.
class _CheckBox extends StatelessWidget {
  const _CheckBox({super.key, required this.checked, required this.label, required this.onPressed});
  final bool checked;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: checked,
    label: label,
    child: InkResponse(
      onTap: onPressed,
      radius: 26,
      child: SizedBox(
        width: 48,
        height: 76,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: checked ? JovxColors.success : Colors.white,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: checked ? JovxColors.success : JovxColors.gray, width: 1.5),
            ),
            child: checked ? const Icon(Icons.check_rounded, size: 20, color: Colors.white) : null,
          ),
        ),
      ),
    ),
  );
}

/// Where a line has no picture of its own: an icon on the same square.
class PartnerInvoiceIconSquare extends StatelessWidget {
  const PartnerInvoiceIconSquare({super.key, required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 56,
    height: 56,
    decoration: BoxDecoration(color: JovxColors.mintSoft, borderRadius: BorderRadius.circular(JovxRadii.sm)),
    child: Icon(icon, color: JovxColors.success),
  );
}

class _Picture extends StatelessWidget {
  const _Picture({required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    const empty = PartnerInvoiceIconSquare(icon: Icons.inventory_2_outlined);
    final picture = url;
    if (picture == null) return empty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(JovxRadii.sm),
      child: JovxCachedNetworkImage(
        url: picture,
        width: 56,
        height: 56,
        placeholderBuilder: () => empty,
        errorBuilder: () => empty,
      ),
    );
  }
}

class _Quantity extends StatelessWidget {
  const _Quantity({required this.product, required this.quantity, required this.controller});
  final PartnerSellableProduct product;
  final int quantity;
  final PartnerInvoiceController controller;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 6),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button(
          key: 'plus-${product.id}',
          tooltip: JovxPartnerSalesStrings.addProduct(product.name),
          icon: Icons.add,
          onPressed: () => controller.change(product, 1),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 28),
          child: Text(
            '$quantity',
            key: ValueKey('qty-${product.id}'),
            textAlign: TextAlign.center,
            style: JovxTypography.numericDisplay.copyWith(color: JovxColors.evergreen, fontSize: 22),
          ),
        ),
        _button(
          key: 'minus-${product.id}',
          tooltip: JovxPartnerSalesStrings.reduceProduct(product.name),
          icon: quantity == 1 ? Icons.delete_outline : Icons.remove,
          onPressed: () => controller.change(product, -1),
        ),
      ],
    ),
  );

  Widget _button({
    required String key,
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) => IconButton.outlined(
    key: ValueKey(key),
    tooltip: tooltip,
    onPressed: controller.submitting ? null : onPressed,
    padding: EdgeInsets.zero,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: JovxColors.evergreen,
      side: const BorderSide(color: JovxColors.emerald),
      fixedSize: const Size(42, 42),
    ),
    icon: Icon(icon),
  );
}
