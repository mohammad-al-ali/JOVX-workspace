import 'package:flutter/material.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/router/app_shell.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../domain/store_models.dart';
import 'store_controller.dart';
import 'store_cart_notice.dart';
import 'my_orders_entry_screen.dart';
import 'store_widgets.dart';
import '../../../core/design/jovx_spacing.dart';

class StoreCheckoutScreen extends StatefulWidget {
  final JovxStoreController store;
  const StoreCheckoutScreen({super.key, required this.store});

  @override
  State<StoreCheckoutScreen> createState() => _StoreCheckoutScreenState();
}

class _StoreCheckoutScreenState extends State<StoreCheckoutScreen> {
  StoreOrder? created;
  String error = '';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (created != null) return _success(created!);
        final groups = widget.store.cartGroups();
        if (groups.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('السلة')),
            body: SingleChildScrollView(
              child: Align(
                alignment: const Alignment(0, -0.22),
                child: Padding(
                  padding: const EdgeInsets.all(JovxSpacing.lg),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(JovxSpacing.lg),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: JovxColors.lightGray),
                      boxShadow: JovxShadows.softLift,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StoreCartNotice(store: widget.store),
                        Container(
                          width: 78,
                          height: 78,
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
                        const SizedBox(height: 14),
                        const Text(
                          'سلتك فارغة',
                          style: TextStyle(
                            color: JovxColors.ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'ارجع للمتجر واختر ما يناسبك، وبعدها كمل طلبك من هنا.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: JovxColors.gray,
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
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
                ),
              ),
            ),
          );
        }
        final itemsTotal = widget.store.cartTotal();
        final grandTotal = itemsTotal;

        return Scaffold(
          appBar: AppBar(title: const Text('إتمام الطلب')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
            children: [
              StoreCartNotice(store: widget.store),
              const _CheckoutSectionTitle(
                icon: Icons.shopping_bag_outlined,
                title: 'طريقة الاستلام',
              ),
              const SizedBox(height: 10),
              ...groups.entries.map((entry) {
                final lines = entry.value;
                final seller = lines.first.product.seller;
                final methods = widget.store.allowedMethods(lines);
                final sellerTotal = lines.fold<int>(
                  0,
                  (sum, line) =>
                      sum + line.lineTotal(member: widget.store.isMember),
                );
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(JovxSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    seller,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  Text('${lines.length} منتج'),
                                ],
                              ),
                            ),
                            Text(
                              storeMoney(sellerTotal),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (methods.isEmpty)
                          Text(
                            'لا توجد طريقة استلام مشتركة لهذه المنتجات.',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else if (methods.length == 1 && methods.first == 'digital')
                          const ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.bolt_outlined),
                            title: Text('تسليم رقمي'),
                            subtitle: Text('يصبح جاهزًا في حسابك بعد تأكيد الطلب.'),
                          )
                        else
                          const ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.storefront_outlined),
                            title: Text('استلام من الفرع'),
                            subtitle: Text('استلم طلبك من الشريك عندما يصبح جاهزًا.'),
                          ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('الدفع عند الاستلام',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    widget.store.checkoutPaymentSupported
                        ? 'ادفع عند استلام الطلب. يُسجّل التوفير بعد اكتماله.'
                        : 'طريقة الدفع الحالية غير متاحة لهذه السلة.',
                  ),
                  trailing: StoreBadge(
                    widget.store.checkoutPaymentSupported
                        ? 'متاح'
                        : 'غير متاح',
                    value:
                        widget.store.checkoutPaymentSupported,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _totalRow('المنتجات', itemsTotal),
                      const Divider(height: 24),
                      _totalRow('الإجمالي النهائي', grandTotal, strong: true),
                    ],
                  ),
                ),
              ),
              if (error.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(JovxSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(error)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: widget.store.submittingOrder ||
                      widget.store.checkoutHasInvalidFulfillment ||
                      !widget.store.checkoutPaymentSupported
                  ? null
                  : _submit,
              icon: widget.store.submittingOrder
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.receipt_long_outlined),
              label: Text(
                widget.store.submittingOrder
                    ? 'جاري إنشاء الطلب...'
                    : 'تأكيد وإرسال الطلب',
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _totalRow(String label, int value, {bool strong = false}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: strong
                ? const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)
                : null,
          ),
          Text(
            storeMoney(value),
            style: TextStyle(
              fontSize: strong ? 20 : 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );

  Future<void> _submit() async {
    try {
      if (!mounted) return;
      setState(() => error = '');
      final order = await widget.store.createOrder();
      if (!mounted) return;
      setState(() {
        created = order;
      });
    } on JovxApiException catch (e) {
      if (!mounted) return;
      setState(() {
        error = _checkoutError(e.code);
      });
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر حفظ محاولة الطلب على الهاتف. أعد المحاولة.');
    }
  }

  Widget _success(StoreOrder order) {
    return Scaffold(
      appBar: AppBar(title: const Text('تم إنشاء الطلب')),
      body: ListView(
        padding: const EdgeInsets.all(JovxSpacing.ml),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(JovxSpacing.lg),
              child: Column(
                children: [
                  Container(
                    width: 82,
                    height: 82,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: JovxColors.mintSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 52,
                      color: JovxColors.success,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const StoreBadge('طلب حقيقي محفوظ', value: true),
                  const SizedBox(height: 12),
                  const Text(
                    'تم إنشاء طلبك',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
                  ),
                  Text(order.orderNumber),
                  const SizedBox(height: 18),
                  Text(
                    order.isCashOnPickup
                        ? 'تم إرسال الطلب إلى الشريك. ادفع عند الاستلام بعد أن يصبح الطلب جاهزًا.'
                        : 'تم إنشاء الطلب.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'الحالة الآن: ${storeStatusLabel(order.subOrders.isEmpty ? order.status : order.subOrders.first.status)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (order.savingsTotal > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'بعد إكمال الطلب سيضاف ${storeMoney(order.savingsTotal)} إلى توفيرك.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: JovxColors.emerald,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (order.reservationExpiresAt != null) ...[
                    const SizedBox(height: 8),
                    Text(_reservationText(order)),
                  ],
                  const Divider(height: 30),
                  _totalRow('الإجمالي', order.total, strong: true),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MyOrdersEntryScreen(controller: widget.store.app),
                      ),
                    ),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('عرض طلباتي'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () async {
                      await requestJovxShellTab(2);
                      if (!context.mounted) return;
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    child: const Text('العودة للمتجر'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _CheckoutSectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _CheckoutSectionTitle({
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: JovxColors.mintSoft,
            borderRadius:
                BorderRadius.circular(JovxRadii.sm),
          ),
          child: Icon(
            icon,
            size: 20,
            color: JovxColors.emerald,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: JovxColors.evergreen,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

String _checkoutError(String code) {
  if (code.startsWith('JOVX_STORE_OUT_OF_STOCK')) {
    return 'الكمية المطلوبة لم تعد متوفرة.';
  }
  if (code.startsWith('JOVX_STORE_DELIVERY_NOT_AVAILABLE')) {
    return 'طريقة الاستلام غير متاحة لأحد المنتجات.';
  }
  if (code.startsWith('JOVX_STORE_PICKUP_NOT_AVAILABLE')) {
    return 'الاستلام غير متاح لأحد المنتجات.';
  }
  const map = {
    'JOVX_PARTNER_DELIVERY_PAUSED': 'الاستلام من الفرع غير متاح لهذا المنتج حالياً.',
    'JOVX_STORE_PRODUCT_UNAVAILABLE': 'أحد المنتجات لم يعد متاحًا.',
    'JOVX_STORE_DELIVERY_ADDRESS_REQUIRED': 'تعذر اعتماد طريقة الاستلام لهذا الطلب.',
    'JOVX_STORE_FULFILLMENT_INVALID': 'طريقة الاستلام غير متاحة لهذه السلة.',
    'JOVX_MEMBERSHIP_NOT_ACTIVE': 'عضوية JOVX غير فعالة.',
    'JOVX_STORE_PREPAY_UNAVAILABLE':
        'هذه السلة تحتاج دفعًا إلكترونيًا، وهو غير مفعّل حاليًا.',
    'JOVX_STORE_MIXED_CASH_METHODS':
        'لا يمكن جمع طرق الاستلام المختلفة في طلب واحد.',
    'JOVX_STORE_IDEMPOTENCY_INVALID':
        'تعذر تأمين الطلب ضد التكرار. حاول مرة أخرى.',
    'STORE_CHECKOUT_STORAGE_FAILED': 'تعذر حفظ محاولة الطلب على الهاتف. لم يُرسل الطلب؛ أعد المحاولة.',
    'STORE_ORDER_RESPONSE_INVALID': 'لم نتمكن من تأكيد النتيجة. راجع طلباتك أو أعد المحاولة بالطلب نفسه.',
    'NETWORK_TIMEOUT': 'لم يصل تأكيد الطلب. راجع طلباتك أو أعد المحاولة؛ سنستخدم محاولة الطلب نفسها.',
    'NETWORK_ERROR': 'انقطع الاتصال قبل تأكيد النتيجة. راجع طلباتك أو أعد المحاولة بالطلب نفسه.',
  };
  return map[code] ?? 'تعذر إنشاء الطلب.';
}

String _reservationText(StoreOrder order) {
  final expiry = order.reservationExpiresAt;
  if (expiry == null || order.paymentStatus != 'pending') return '';
  final minutes = expiry.difference(DateTime.now()).inMinutes;
  if (minutes <= 0) return 'انتهت مهلة حجز المخزون.';
  return 'حجز المخزون متاح لمدة ${minutes + 1} دقيقة تقريبًا.';
}
