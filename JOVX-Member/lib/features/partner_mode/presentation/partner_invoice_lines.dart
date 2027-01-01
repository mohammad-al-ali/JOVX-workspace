import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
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
    return PartnerInvoiceLineBox(
      chosen: quantity > 0,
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
            if (!total && p.price != p.memberPrice)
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
        else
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
      trailing: _Stepper(product: p, quantity: quantity, controller: controller),
    );
  }
}

/// The frame every line of the invoice shares.
class PartnerInvoiceLineBox extends StatelessWidget {
  const PartnerInvoiceLineBox({
    super.key,
    required this.chosen,
    required this.picture,
    required this.title,
    required this.details,
    required this.trailing,
  });

  final bool chosen;
  final Widget picture;
  final String title;
  final List<Widget> details;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(JovxRadii.md),
      border: Border.all(color: chosen ? JovxColors.emerald : JovxColors.lightGray),
    ),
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
        const SizedBox(width: 6),
        trailing,
      ],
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

/// "+" keeps its place when the quantity appears, so pressing it again adds again.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.product, required this.quantity, required this.controller});
  final PartnerSellableProduct product;
  final int quantity;
  final PartnerInvoiceController controller;

  @override
  Widget build(BuildContext context) {
    final busy = controller.submitting;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (quantity > 0) ...[
          IconButton(
            key: ValueKey('minus-${product.id}'),
            tooltip: JovxPartnerSalesStrings.reduceProduct(product.name),
            onPressed: busy ? null : () => controller.change(product, -1),
            icon: Icon(quantity == 1 ? Icons.delete_outline : Icons.remove),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 22),
            child: Text(
              '$quantity',
              key: ValueKey('qty-${product.id}'),
              textAlign: TextAlign.center,
              style: JovxTypography.label.copyWith(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          const SizedBox(width: 4),
        ],
        IconButton.filled(
          key: ValueKey('plus-${product.id}'),
          tooltip: JovxPartnerSalesStrings.addProduct(product.name),
          onPressed: busy ? null : () => controller.change(product, 1),
          style: IconButton.styleFrom(
            backgroundColor: JovxColors.evergreen,
            foregroundColor: Colors.white,
            minimumSize: const Size(46, 46),
          ),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
