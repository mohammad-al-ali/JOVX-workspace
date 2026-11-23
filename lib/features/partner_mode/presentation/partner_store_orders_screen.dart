
import 'dart:async';

import 'package:flutter/material.dart';
import 'partner_handoff_dialog.dart';

import '../../../core/network/jovx_api.dart';
import '../../store/presentation/store_widgets.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import '../domain/partner_store_order_models.dart';
import 'partner_visual.dart';
import '../services/partner_push_signal.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_status_pill.dart';

class PartnerStoreOrdersScreen
    extends StatefulWidget {
  final PartnerRepository repository;
  final String? focusOrderId;

  const PartnerStoreOrdersScreen({
    super.key,
    required this.repository,
    this.focusOrderId,
  });

  @override
  State<PartnerStoreOrdersScreen>
      createState() =>
          _PartnerStoreOrdersScreenState();
}

class _PartnerStoreOrdersScreenState
    extends State<PartnerStoreOrdersScreen> with WidgetsBindingObserver {
  List<PartnerStoreOrder> orders = const [];
  Timer? refreshTimer;

  bool loading = true;
  bool refreshing = false;
  String busyId = '';
  bool statusChangeInProgress = false;
  String error = '';
  String filter = 'active';
  bool appActive = true;
  Future<void>? inFlight;
  DateTime? lastUpdated;
  bool needsRefresh = true;
  bool focused = false;
  String search = '';

  String get freshnessLabel {
    if (lastUpdated == null) return 'لم يكتمل التحديث بعد';
    final time = lastUpdated!.toLocal();
    final text = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    return needsRefresh ? 'تعذر التحديث • آخر نجاح $text' : 'آخر تحديث $text';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PartnerPushSignal.revision.addListener(_onPartnerPush);
    load();

    refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        final routeIsCurrent = mounted && (ModalRoute.of(context)?.isCurrent ?? false);
        if (routeIsCurrent && appActive && !loading && !refreshing && busyId.isEmpty) {
          load(silent: true);
        }
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    appActive = state == AppLifecycleState.resumed;
    if (appActive && mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      load(silent: orders.isNotEmpty);
    }
  }

  void _onPartnerPush() {
    if (!mounted || loading || refreshing || busyId.isNotEmpty) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    load(silent: orders.isNotEmpty);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    PartnerPushSignal.revision.removeListener(_onPartnerPush);
    refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> load({bool silent = false}) {
    return inFlight ??= _fetch(silent: silent).whenComplete(() => inFlight = null);
  }

  Future<void> _fetch({required bool silent}) async {
    if (!mounted) return;
    setState(() { refreshing = true; loading = orders.isEmpty; });
    try {
      final next = await widget.repository.storeOrders();
      if (!mounted) return;
      setState(() {
        orders = next;
        error = '';
        needsRefresh = false;
        lastUpdated = DateTime.now();
        if (!focused && widget.focusOrderId != null) { filter = 'all'; focused = true; }
      });
    } catch (e) {
      if (mounted) setState(() { needsRefresh = true; error = 'تعذر تحديث الطلبات. المعروض هو آخر نسخة وصلت. ${partnerErrorText(e)}'; });
    } finally {
      if (mounted) setState(() { loading = false; refreshing = false; });
    }
  }

  List<PartnerStoreOrder> get visibleOrders {
    final result = filteredOrders.where((order) => search.trim().isEmpty ||
        '${order.orderNumber} ${order.sellerName}'.toLowerCase().contains(search.trim().toLowerCase())).toList();
    if (widget.focusOrderId != null) result.sort((a, b) => (a.id == widget.focusOrderId || a.orderId == widget.focusOrderId ? 0 : 1).compareTo(b.id == widget.focusOrderId || b.orderId == widget.focusOrderId ? 0 : 1));
    return result;
  }

  List<PartnerStoreOrder> get filteredOrders {
    switch (filter) {
      case 'completed':
        return orders
            .where(
              (order) =>
                  order.status == 'completed',
            )
            .toList();
      case 'cancelled':
        return orders
            .where(
              (order) =>
                  order.status == 'cancelled',
            )
            .toList();
      case 'all':
        return orders;
      default:
        return orders
            .where((order) => order.active)
            .toList();
    }
  }

  Future<void> changeStatus(PartnerStoreOrder order, String next) async {
    if (!mounted || statusChangeInProgress || busyId.isNotEmpty ||
        refreshing || needsRefresh) return;
    setState(() => statusChangeInProgress = true);
    try {
      await _changeStatus(order, next);
    } finally {
      if (mounted) setState(() => statusChangeInProgress = false);
    }
  }

  Future<void> _changeStatus(
    PartnerStoreOrder order,
    String next,
  ) async {
    if (busyId.isNotEmpty || refreshing || needsRefresh) return;

    if (next == 'cancelled') {
      final approved =
          await _confirm(
        title: 'إلغاء الطلب؟',
        body:
            'سيختفي الطلب من قائمة التنفيذ وتعود الكمية إلى المخزون.',
        confirm: 'إلغاء الطلب',
      );

      if (!approved) return;
    }

    var handoffCode = '';
    if (next == 'completed' && order.method != 'digital') {
      final entered = await _handoffCode(order);
      if (entered == null) return;
      handoffCode = entered;
    } else if (next == 'completed') {
      final approved = await _confirm(
        title: 'إكمال التسليم الرقمي؟',
        body: 'أكد فقط بعد إتاحة المنتج الرقمي للعضو.',
        confirm: 'إكمال الطلب',
      );
      if (!approved) return;
    }

    if (!mounted || busyId.isNotEmpty || refreshing || needsRefresh) return;
    busyId = order.id;
    needsRefresh = true;
    error = '';
    setState(() {});

    try {
      await widget.repository
          .setStoreOrderStatus(
        suborderId: order.id,
        status: next,
        handoffCode: handoffCode,
      );

      await load(silent: true);
      if (needsRefresh) error = 'تم إرسال تحديث الحالة، لكن تعذر جلب النتيجة الجديدة. حدّث القائمة قبل متابعة الطلب.';
    } on JovxApiException catch (e) {
      error = '${_statusError(e)} حدّث القائمة للتحقق من الحالة قبل المحاولة مجددًا.';
    } catch (_) {
      error = 'تعذر تحديث حالة الطلب.';
    } finally {
      busyId = '';
      if (mounted) setState(() {});
    }
  }

  String _statusError(JovxApiException error) {
    final remaining = error.data['attempts_remaining'];
    return switch (error.code) {
      'JOVX_HANDOFF_CODE_INVALID' => remaining == null
          ? 'رمز التسليم غير صحيح.'
          : 'رمز التسليم غير صحيح، بقيت $remaining محاولات.',
      'JOVX_HANDOFF_CODE_EXPIRED' =>
        'انتهت صلاحية الرمز. اطلب من العضو إنشاء رمز جديد.',
      'JOVX_HANDOFF_CODE_LOCKED' =>
        'تم إيقاف الرمز بعد محاولات خاطئة. اطلب رمزًا جديدًا.',
      'JOVX_HANDOFF_CODE_REQUIRED' || 'JOVX_HANDOFF_PROOF_REQUIRED' =>
        'اطلب رمز التسليم من العضو.',
      'JOVX_HANDOFF_CODE_CONSUMED' => 'استُخدم هذا الرمز مسبقًا.',
      _ => partnerErrorText(error),
    };
  }

  Future<String?> _handoffCode(PartnerStoreOrder order) {
    return showDialog<String>(
      context: context,
      builder: (_) => PartnerHandoffDialog(
        cashOnPickup: order.paymentMethod == 'cash_on_pickup',
      ),
    );
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String confirm,
  }) async {
    final result = await showJovxConfirm(context, title: title, body: body, confirmText: confirm, cancelText: 'رجوع');

    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    final rows = visibleOrders;
    final activeCount =
        orders.where((o) => o.active).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('طلبات المتجر'),
        actions: [
          if (activeCount > 0)
            Padding(
              padding:
                  const EdgeInsets.symmetric(
                vertical: 13,
              ),
              child: StoreBadge(
                '$activeCount نشط',
              ),
            ),
          IconButton(
            tooltip: 'تحديث',
            onPressed: refreshing
                ? null
                : () => load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => load(),
        child: ListView(
          physics:
              const AlwaysScrollableScrollPhysics(),
          padding:
              const EdgeInsets.fromLTRB(
            16,
            12,
            16,
            32,
          ),
          children: [
            PartnerScreenIntro(
              eyebrow: 'طلبات المتجر',
              title: activeCount > 0 ? '$activeCount طلب يحتاج متابعة' : 'الطلبات مرتبة وواضحة',
              subtitle: 'ابدأ بالنشطة ثم حرّك حالة الطلب حسب التنفيذ الفعلي.',
              icon: Icons.receipt_long_rounded,
              trailing: JovxStatusPill(label: needsRefresh ? 'يحتاج تحديثًا' : 'متصل', kind: needsRefresh ? JovxStatusKind.warning : JovxStatusKind.success),
            ),
            const SizedBox(height: 14),
            Text(freshnessLabel, key: const Key('partner-orders-freshness')),
            if (refreshing) const LinearProgressIndicator(),
            const SizedBox(height: 10),
            TextField(decoration: const InputDecoration(labelText: 'ابحث برقم الطلب أو المتجر', prefixIcon: Icon(Icons.search)), onChanged: (value) => setState(() => search = value)),
            if (widget.focusOrderId != null && !loading && !orders.any((o) => o.id == widget.focusOrderId || o.orderId == widget.focusOrderId))
              const Text('الطلب المشار إليه غير موجود ضمن الطلبات المتاحة لهذا الحساب.'),
            const SizedBox(height: 10),
            _filters(),
            if (error.isNotEmpty) ...[
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.all(14),
                  child: Text(
                    error,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .error,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (loading && orders.isEmpty)
              const Padding(
                padding:
                    EdgeInsets.only(top: 100),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (rows.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(JovxSpacing.lg),
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 48,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'لا توجد طلبات في هذه القائمة.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...rows.map(_orderCard),
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          selected: filter == 'active',
          label: const Text('النشطة'),
          onSelected: (_) {
            setState(() => filter = 'active');
          },
        ),
        ChoiceChip(
          selected: filter == 'completed',
          label: const Text('المكتملة'),
          onSelected: (_) {
            setState(
              () => filter = 'completed',
            );
          },
        ),
        ChoiceChip(
          selected: filter == 'cancelled',
          label: const Text('الملغاة'),
          onSelected: (_) {
            setState(
              () => filter = 'cancelled',
            );
          },
        ),
        ChoiceChip(
          selected: filter == 'all',
          label: const Text('الكل'),
          onSelected: (_) {
            setState(() => filter = 'all');
          },
        ),
      ],
    );
  }

  Widget _orderCard(
    PartnerStoreOrder order,
  ) {
    final busy = busyId == order.id;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderNumber,
                        textDirection:
                            TextDirection.ltr,
                        style: const TextStyle(
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                      if (order.createdAt != null)
                        Text(
                          _dateTime(
                            order.createdAt!
                                .toLocal(),
                          ),
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall,
                        ),
                    ],
                  ),
                ),
                StoreBadge(
                  storeStatusLabel(
                    order.status,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 19,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    order.customerName.isEmpty
                        ? 'عضو JOVX'
                        : order.customerName,
                    style: const TextStyle(
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                ),
                if (order.customerPhone.isNotEmpty)
                  Text(
                    order.customerPhone,
                    textDirection:
                        TextDirection.ltr,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  fulfillmentIcon(
                    order.method,
                  ),
                  size: 19,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    fulfillmentLabel(
                      order.method,
                    ),
                  ),
                ),
                Text(
                  storePaymentMethodLabel(
                    order.paymentMethod,
                  ),
                  style: const TextStyle(
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'الطلب',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            ...order.items.map(
              (item) => Padding(
                padding:
                    const EdgeInsets.symmetric(
                  vertical: 3,
                ),
                child: Row(
                  children: [
                    Text('${item.qty} ×'),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(item.name),
                    ),
                    Text(
                      storeMoney(
                        item.lineTotal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 22),
            Row(
              mainAxisAlignment:
                  MainAxisAlignment
                      .spaceBetween,
              children: [
                const Text(
                  'الإجمالي',
                  style: TextStyle(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                Text(
                  storeMoney(order.total),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (order.savingsTotal > 0)
              Padding(
                padding:
                    const EdgeInsets.only(top: 5),
                child: Text(
                  'توفير العضو عند الإكمال: ${storeMoney(order.savingsTotal)}',
                  style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .primary,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            if (busy)
              const Center(
                child:
                    CircularProgressIndicator(),
              )
            else
              IgnorePointer(ignoring: statusChangeInProgress || busyId.isNotEmpty || refreshing || needsRefresh, child: Opacity(opacity: statusChangeInProgress || busyId.isNotEmpty || refreshing || needsRefresh ? 0.5 : 1, child: _actions(order))),
          ],
        ),
      ),
    );
  }

  Widget _actions(
    PartnerStoreOrder order,
  ) {
    if (order.method == 'delivery' &&
        !const ['completed', 'delivered', 'cancelled', 'canceled'].contains(order.status)) {
      return const _PartnerOrderActionNotice(
        icon: Icons.info_outline,
        text: 'طلب سابق يحتاج متابعة من الإدارة.',
      );
    }
    switch (order.status) {
      case 'pending':
        return Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () =>
                    changeStatus(
                  order,
                  'accepted',
                ),
                icon:
                    const Icon(Icons.check),
                label:
                    const Text('قبول الطلب'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => changeStatus(
                order,
                'cancelled',
              ),
              child: const Text('رفض'),
            ),
          ],
        );

      case 'accepted':
        return FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize:
                const Size.fromHeight(46),
          ),
          onPressed: () => changeStatus(
            order,
            'preparing',
          ),
          icon: const Icon(
            Icons.local_cafe_outlined,
          ),
          label: const Text('بدء التجهيز'),
        );

      case 'preparing':
        final readyLabel = switch (order.method) {
          'digital' => 'جاهز للتسليم الرقمي',
          _ => 'جاهز لاستلام العميل',
        };
        return FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize:
                const Size.fromHeight(46),
          ),
          onPressed: () => changeStatus(
            order,
            'ready',
          ),
          icon: const Icon(
            Icons.shopping_bag_outlined,
          ),
          label: Text(readyLabel),
        );

      case 'ready':
        return FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize:
                const Size.fromHeight(46),
          ),
          onPressed: () => changeStatus(
            order,
            'completed',
          ),
          icon: const Icon(
            Icons.verified_outlined,
          ),
          label: const Text(
            'تم التسليم واستلام المبلغ',
          ),
        );

      case 'out_for_delivery':
        return FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize:
                const Size.fromHeight(46),
          ),
          onPressed: () => changeStatus(
            order,
            'completed',
          ),
          icon: const Icon(
            Icons.verified_outlined,
          ),
          label: const Text('تم التسليم'),
        );

      case 'completed':
        return const Row(
          children: [
            Icon(Icons.check_circle),
            SizedBox(width: 7),
            Text(
              'تم إكمال الطلب',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );

      case 'cancelled':
        return const Row(
          children: [
            Icon(Icons.cancel_outlined),
            SizedBox(width: 7),
            Text('الطلب ملغي'),
          ],
        );

      default:
        return Text(
          storeStatusLabel(order.status),
        );
    }
  }
}

class _PartnerOrderActionNotice extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PartnerOrderActionNotice({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF16C47F);
    return Container(
      width: double.infinity,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F1EC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _dateTime(DateTime date) {
  final day =
      date.day.toString().padLeft(2, '0');
  final month =
      date.month.toString().padLeft(2, '0');
  final hour =
      date.hour.toString().padLeft(2, '0');
  final minute =
      date.minute.toString().padLeft(2, '0');

  return '$day/$month/${date.year} · $hour:$minute';
}


