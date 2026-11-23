import 'package:flutter/material.dart';
import '../../../core/router/app_shell.dart';
import '../../../core/design/jovx_colors.dart';
import 'store_checkout_screen.dart';
import 'store_controller.dart';
import 'store_cart_notice.dart';
import 'store_widgets.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';

class StoreCartScreen extends StatelessWidget {
  final JovxStoreController store;
  final Future<void> Function() onRequireLogin;

  const StoreCartScreen({
    super.key,
    required this.store,
    required this.onRequireLogin,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final groups = store.cartGroups();
        final lines = groups.values.expand((e) => e).toList();
        final publicTotal = lines.fold<int>(
          0,
          (sum, line) => sum + (line.product.price * line.qty),
        );
        final memberTotal = store.cartTotal();
        final memberSavings = store.isMember && publicTotal > memberTotal
            ? publicTotal - memberTotal
            : 0;
        return Scaffold(
          appBar: AppBar(title: const Text('السلة')),
          body: Column(children: [
            StoreCartNotice(store: store),
            Expanded(child: lines.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(JovxSpacing.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 78,
                          height: 78,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: JovxColors.mintSoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            size: 38,
                            color: JovxColors.emerald,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'سلتك فارغة',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'أضف منتجاتك المفضلة وارجع لإكمال الطلب من هنا.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: JovxColors.gray,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () async {
                            await requestJovxShellTab(2);
                            if (!context.mounted) return;
                            Navigator.of(context).popUntil(
                              (route) => route.isFirst,
                            );
                          },
                          icon: const Icon(Icons.storefront_outlined),
                          label: const Text('العودة للتسوق'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
                  children: [
                    Text(
                      '${store.cartCount} قطعة من ${groups.length} بائع',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    ...lines.map(
                      (line) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(JovxRadii.md),
                                child: SizedBox(
                                  width: 76,
                                  height: 76,
                                  child: StoreProductImage(product: line.product),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      line.product.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: JovxColors.evergreen,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      line.product.seller,
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      storeMoney(
                                        line.unitPrice(member: store.isMember),
                                      ),
                                      style: const TextStyle(
                                        color: JovxColors.evergreen,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  IconButton(
                                    onPressed: line.qty >= line.product.stock
                                        ? null
                                        : () => store.changeCartQty(line.product.id, 1),
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                  Text(
                                    '${line.qty}',
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        store.changeCartQty(line.product.id, -1),
                                    icon: const Icon(Icons.remove_circle_outline),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            _CartSummaryRow(
                              label: 'الإجمالي قبل العضوية',
                              value: storeMoney(publicTotal),
                              muted: memberSavings > 0,
                            ),
                            if (memberSavings > 0) ...[
                              const SizedBox(height: 8),
                              _CartSummaryRow(
                                label: 'توفير العضوية',
                                value: '- ${storeMoney(memberSavings)}',
                                valueColor: JovxColors.emerald,
                              ),
                            ],
                            const Divider(height: 24),
                            _CartSummaryRow(
                              label: 'الإجمالي',
                              value: storeMoney(memberTotal),
                              strong: true,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'نتحقق من توفر المنتجات وأسعارها عند تأكيد طلبك.',
                              style: TextStyle(color: JovxColors.gray, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ),
          ]),
          bottomNavigationBar: lines.isEmpty
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: () async {
                      if (!store.isMember) {
                        await onRequireLogin();
                        return;
                      }
                      store.trackCheckoutStart();
                      if (!context.mounted) return;
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StoreCheckoutScreen(store: store),
                        ),
                      );
                    },
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(
                      store.isMember ? 'متابعة للطلب' : 'سجّل الدخول لإكمال الطلب',
                    ),
                  ),
                ),
        );
      },
    );
  }
}


class _CartSummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;
  final bool muted;
  final Color? valueColor;

  const _CartSummaryRow({
    required this.label,
    required this.value,
    this.strong = false,
    this.muted = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: strong ? JovxColors.ink : JovxColors.gray,
            fontSize: strong ? 16 : 14,
            fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: valueColor ?? (muted ? JovxColors.gray : JovxColors.evergreen),
            fontSize: strong ? 22 : 15,
            fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
            decoration: muted ? TextDecoration.lineThrough : null,
          ),
        ),
      ],
    );
  }
}
