import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../domain/partner_home_repository.dart';
import 'partner_home_controller.dart';
import 'partner_sale_list.dart';

/// The partner's home is the sales, nothing else (owner request 2026-12-28): newest
/// first, the next page read as the partner scrolls down. The period figures live on
/// the statistics page and the balance on the wallet tab; only a low balance warns here.
class PartnerHomeScreen extends StatelessWidget {
  const PartnerHomeScreen({super.key, required this.controller, required this.onOpenSale});

  final PartnerHomeController controller;
  final ValueChanged<PartnerSaleItem> onOpenSale;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => JovxBarOverGreen(
      child: PartnerLoadOnScroll(
        sales: controller,
        child: RefreshIndicator(
            onRefresh: controller.load,
            child: CustomScrollView(
              key: const Key('partner-home-sales'),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: JovxBrandTopPanel(child: _Head(controller: controller))),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  sliver: _SalesSliver(controller: controller, onOpenSale: onOpenSale),
                ),
                SliverToBoxAdapter(child: PartnerSalesFooter(sales: controller)),
              ],
            ),
        ),
      ),
    ),
  );
}

/// The green head: what the page is, whose it is, and the low-balance warning.
class _Head extends StatelessWidget {
  const _Head({required this.controller});
  final PartnerHomeController controller;

  @override
  Widget build(BuildContext context) {
    final header = controller.header.value;
    final balance = controller.wallet.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(JovxPartnerHomeStrings.salesTitle, style: JovxTypography.h2.copyWith(color: JovxColors.brandCream, fontSize: 24)),
        if (header != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              header.partnerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: JovxTypography.body.copyWith(color: JovxColors.brandCream.withValues(alpha: .8), fontSize: 14),
            ),
          ),
        if (balance != null && balance.low) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: JovxColors.brandGold, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: JovxColors.evergreen, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    JovxPartnerHomeStrings.walletLow,
                    style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The sales as one white card, its rows built only as they come into view.
class _SalesSliver extends StatelessWidget {
  const _SalesSliver({required this.controller, required this.onOpenSale});
  final PartnerHomeController controller;
  final ValueChanged<PartnerSaleItem> onOpenSale;

  @override
  Widget build(BuildContext context) {
    final PartnerSection<List<PartnerSaleItem>> section = controller.sales;
    final sales = section.value;
    if (sales == null) {
      return SliverToBoxAdapter(
        child: section.failed
            ? JovxErrorState(message: partnerFailureText(section.failure!), onRetry: controller.loadSales)
            : const JovxSkeletonBar(height: 240, radius: 18),
      );
    }
    if (sales.isEmpty) {
      return SliverToBoxAdapter(
        child: section.failed
            ? JovxErrorState(message: partnerFailureText(section.failure!), onRetry: controller.loadSales)
            : JovxEmptyState(icon: Icons.receipt_long_outlined, title: JovxPartnerHomeStrings.recentEmpty),
      );
    }
    return DecoratedSliver(
      decoration: partnerPanelDecoration(),
      sliver: SliverList.separated(
        itemCount: sales.length,
        separatorBuilder: (_, _) => const Divider(height: 1, color: JovxColors.lightGray),
        itemBuilder: (_, i) => Material(type: MaterialType.transparency, child: PartnerSaleRow(sale: sales[i], onOpen: onOpenSale)),
      ),
    );
  }
}
