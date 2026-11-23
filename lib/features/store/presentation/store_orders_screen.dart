import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/widgets/order_week_selector.dart';
import '../../../core/widgets/order_week_cards.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../domain/store_models.dart';
import 'store_controller.dart';
import 'store_widgets.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

enum _OrdersFilter { all, active, completed, cancelled }

class StoreOrdersScreen extends StatefulWidget {
  final JovxStoreController store;
  final String? initialOrderId;
  final bool embedded;

  const StoreOrdersScreen({
    super.key,
    required this.store,
    this.initialOrderId,
    this.embedded = false,
  });

  @override
  State<StoreOrdersScreen> createState() => _StoreOrdersScreenState();
}

class _StoreOrdersScreenState extends State<StoreOrdersScreen> with WidgetsBindingObserver {
  JovxStoreController get store => widget.store;

  List<StoreOrder> _orders = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String _error = '';
  int _weekOffset = 0;
  int _request = 0;
  String? _identity;

  void _identityChanged() {
    final identity = store.app.sessions.memberIdentity;
    if (_identity == identity || !mounted) return;
    _identity = identity;
    _orders = const [];
    _weekOffset = 0;
    unawaited(_load());
  }

  Future<void> _load({bool more = false}) async {
    if (!mounted) return;
    if (more && (_loading || _loadingMore || !_hasMore)) return;
    final request = ++_request;
    final identity = store.app.sessions.memberIdentity;
    setState(() { if (more) { _loadingMore = true; } else { _loading = true; } _error = ''; });
    try {
      final rows = await store.repository.ordersPage(offset: more ? _orders.length : 0, weekOffset: _weekOffset);
      if (!mounted || request != _request || identity != store.app.sessions.memberIdentity) return;
      setState(() {
        _orders = more ? [..._orders, ...rows.where((r) => !_orders.any((o) => o.backendId == r.backendId))] : rows;
        _hasMore = rows.length == 50;
      });
    } catch (_) {
      if (mounted && request == _request) setState(() => _error = 'تعذر تحميل الطلبات. اسحب للمحاولة مجددًا.');
    } finally {
      if (mounted && request == _request) setState(() { _loading = false; _loadingMore = false; });
    }
  }

  void _changeWeek(int offset) {
    setState(() { _weekOffset = offset; _orders = const []; _hasMore = false; });
    unawaited(_load());
  }
  _OrdersFilter filter = _OrdersFilter.all;
  bool _appForeground = true;
  bool _initialOrderOpened = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _identity = store.app.sessions.memberIdentity;
    store.app.addListener(_identityChanged);
    Future.microtask(_load);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appForeground = state == AppLifecycleState.resumed;
    if (_appForeground && !_loading && !_loadingMore) {
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.app.removeListener(_identityChanged);
    _request++;
    super.dispose();
  }

  void _openInitialOrderIfReady() {
    if (_initialOrderOpened || widget.initialOrderId == null) return;
    StoreOrder? target;
    for (final order in _orders) {
      if (order.backendId == widget.initialOrderId) {
        target = order;
        break;
      }
    }
    if (target == null) {
      if (_loading || _error.isNotEmpty) return;
      _initialOrderOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_openArchivedOrder(widget.initialOrderId!));
      });
      return;
    }
    _initialOrderOpened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showOrderDetails(context, target!);
    });
  }

  Future<void> _openArchivedOrder(String id) async {
    final identity = store.app.sessions.memberIdentity;
    final generation = store.app.sessions.memberGeneration;
    bool current() => mounted && identity == store.app.sessions.memberIdentity &&
        generation == store.app.sessions.memberGeneration;
    try {
      final order = await store.repository.orderById(id).timeout(const Duration(seconds: 15));
      if (!current()) return;
      if (order != null) {
        await _showOrderDetails(context, order);
      } else {
        showJovxSnack(context, 'هذا الطلب غير متاح في حسابك.');
      }
    } catch (_) {
      if (current()) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('تعذر فتح تفاصيل الطلب.'),
        action: SnackBarAction(label: 'إعادة المحاولة', onPressed: () => _openArchivedOrder(id)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final orders = _orders;
        _openInitialOrderIfReady();
        final activeCount = orders.where(_isActiveOrder).length;
        final completedCount = orders.where(_isCompletedOrder).length;
        final cancelledCount = orders.where(_isCancelledOrder).length;
        final filtered = orders.where((order) {
          return switch (filter) {
            _OrdersFilter.all => true,
            _OrdersFilter.active => _isActiveOrder(order),
            _OrdersFilter.completed => _isCompletedOrder(order),
            _OrdersFilter.cancelled => _isCancelledOrder(order),
          };
        }).toList();

        return Scaffold(
          appBar: widget.embedded ? null : AppBar(
            title: const Text('طلباتي'),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: IconButton.filledTonal(
                  tooltip: 'تحديث الطلبات',
                  onPressed: _loading
                      ? null
                      : () => _load(),
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
              ),
            ],
          ),
          body: Column(children: [
            OrderWeekSelector(offset: _weekOffset, busy: _loading || _loadingMore, onChanged: _changeWeek),
            Expanded(child: RefreshIndicator(
            onRefresh: () => _load(),
            child: _loading && orders.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                    children: const [
                      JovxSkeletonBar(height: 92, radius: 20),
                      SizedBox(height: 12),
                      JovxSkeletonBar(height: 184, radius: 22),
                      SizedBox(height: 12),
                      JovxSkeletonBar(height: 184, radius: 22),
                    ],
                  )
                : orders.isEmpty
                    ? (_error.isEmpty ? _OrdersEmptyState() : ListView(physics: const AlwaysScrollableScrollPhysics(), children: [Padding(padding: const EdgeInsets.all(JovxSpacing.lg), child: Text(_error))]))
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                        children: [
                          _OrdersSummaryCard(
                            total: orders.length,
                            active: activeCount,
                            completed: completedCount,
                            cancelled: cancelledCount,
                          ),
                          const SizedBox(height: 12),
                          _OrdersFilters(
                            value: filter,
                            total: orders.length,
                            active: activeCount,
                            completed: completedCount,
                            cancelled: cancelledCount,
                            onChanged: (value) => setState(() => filter = value),
                          ),
                          const SizedBox(height: 14),
                          if (filtered.isEmpty)
                            _FilteredEmptyState(filter: filter)
                          else
                            ...orderWeekCards<StoreOrder>(
                              orders: filtered, dateOf: (order) => order.date,
                              storageKey: 'store-orders-$_identity-$_weekOffset',
                              buildOrder: (order) {
                              if (_isActiveOrder(order)) {
                                return _ActiveOrderCard(
                                  order: order,
                                  store: store,
                                  busy: store.busyAction,
                                  onCancel: () => _cancel(context, order),
                                );
                              }
                              return _CompactOrderCard(
                                order: order,
                                onTap: () => _showOrderDetails(context, order),
                              );
                            }),
                          if (_hasMore) TextButton(
                            onPressed: _loadingMore ? null : () => _load(more: true),
                            child: Text(_loadingMore ? 'جارٍ التحميل…' : 'المزيد من طلبات الأسبوع'),
                          ),
                          if (_error.isNotEmpty && orders.isNotEmpty)
                            const Text('تعذر تحديث القائمة. اسحب للتحديث والمحاولة مجددًا.'),
                        ],
                      ),
          )),
          ]),
        );
      },
    );
  }

  Future<void> _showOrderDetails(BuildContext context, StoreOrder order) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: .88,
        minChildSize: .58,
        maxChildSize: .97,
        expand: false,
        builder: (context, controller) => _OrderDetailsSheet(
          order: order,
          store: store,
          scrollController: controller,
        ),
      ),
    );
  }

  Future<void> _cancel(BuildContext context, StoreOrder order) async {
    final ok = await showJovxConfirm(
      context,
      title: 'إلغاء الطلب؟',
      body: 'يمكن الإلغاء قبل أن يقبل الشريك الطلب. ستُعاد الكمية إلى المخزون فورًا.',
      confirmText: 'إلغاء الطلب',
      cancelText: 'الاحتفاظ بالطلب',
    );

    if (!ok || !context.mounted) return;

    try {
      await store.cancelOrder(order);
      if (mounted) await _load();
      if (!context.mounted) return;
      showJovxSnack(context, 'تم إلغاء الطلب وإرجاع المخزون.');
    } on JovxApiException catch (error) {
      if (!context.mounted) return;
      final text = switch (error.code) {
        'JOVX_STORE_ORDER_ALREADY_ACCEPTED' =>
          'الشريك قبل الطلب بالفعل، لذلك لم يعد الإلغاء متاحًا من التطبيق.',
        'JOVX_STORE_ORDER_NOT_CANCELLABLE' => 'لا يمكن إلغاء هذا الطلب الآن.',
        _ => 'تعذر إلغاء الطلب.',
      };
      showJovxSnack(context, text);
    }
  }
}

class _OrdersEmptyState extends StatelessWidget {
  const _OrdersEmptyState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(JovxSpacing.lg),
      children: const [
        SizedBox(height: 80),
        DecoratedBox(
          decoration: BoxDecoration(
            color: JovxColors.mintSoft,
            shape: BoxShape.circle,
          ),
          child: SizedBox(
            width: 78,
            height: 78,
            child: Icon(
              Icons.receipt_long_outlined,
              size: 38,
              color: JovxColors.emerald,
            ),
          ),
        ),
        SizedBox(height: 12),
        Text(
          'لا توجد طلبات في هذا الأسبوع',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 6),
        Text(
          'يمكنك الرجوع للأسبوع السابق أو السحب لتحديث الطلبات.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _OrdersSummaryCard extends StatelessWidget {
  final int total;
  final int active;
  final int completed;
  final int cancelled;

  const _OrdersSummaryCard({
    required this.total,
    required this.active,
    required this.completed,
    required this.cancelled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: JovxColors.evergreen,
        borderRadius: BorderRadius.circular(JovxRadii.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'طلبات الأسبوع',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            '$total طلب محمّل · الأحدث يظهر أولًا',
            style: TextStyle(color: Colors.white.withValues(alpha: .76)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _SummaryStat(label: 'نشطة', value: active)),
              const SizedBox(width: 8),
              Expanded(child: _SummaryStat(label: 'مكتملة', value: completed)),
              const SizedBox(width: 8),
              Expanded(child: _SummaryStat(label: 'ملغاة', value: cancelled)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final int value;
  const _SummaryStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(JovxRadii.md),
      ),
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .72),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersFilters extends StatelessWidget {
  final _OrdersFilter value;
  final int total;
  final int active;
  final int completed;
  final int cancelled;
  final ValueChanged<_OrdersFilter> onChanged;

  const _OrdersFilters({
    required this.value,
    required this.total,
    required this.active,
    required this.completed,
    required this.cancelled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final items = <(_OrdersFilter, String, int)>[
      (_OrdersFilter.all, 'الكل', total),
      (_OrdersFilter.active, 'نشطة', active),
      (_OrdersFilter.completed, 'مكتملة', completed),
      (_OrdersFilter.cancelled, 'ملغاة', cancelled),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((item) {
          final selected = value == item.$1;
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ChoiceChip(
              selected: selected,
              onSelected: (_) => onChanged(item.$1),
              label: Text('${item.$2} ${item.$3}'),
              avatar: selected
                  ? const Icon(Icons.check_rounded, size: 16)
                  : null,
              labelStyle: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w700,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _FilteredEmptyState extends StatelessWidget {
  final _OrdersFilter filter;
  const _FilteredEmptyState({required this.filter});

  @override
  Widget build(BuildContext context) {
    final label = switch (filter) {
      _OrdersFilter.active => 'لا توجد طلبات نشطة الآن',
      _OrdersFilter.completed => 'لا توجد طلبات مكتملة بعد',
      _OrdersFilter.cancelled => 'لا توجد طلبات ملغاة',
      _OrdersFilter.all => 'لا توجد طلبات',
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Icon(Icons.receipt_long_outlined, size: 34, color: JovxColors.emerald),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  final StoreOrder order;
  final JovxStoreController store;
  final bool busy;
  final VoidCallback onCancel;

  const _ActiveOrderCard({
    required this.order,
    required this.store,
    required this.busy,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final primarySub = order.subOrders.isEmpty ? null : order.subOrders.first;
    final readyForPickup = primarySub?.method == 'pickup' && primarySub?.status == 'ready';
    final paymentMethod = storePaymentMethodLabel(order.payment);
    final paymentStatus = storePaymentStatusLabel(order.paymentStatus, method: order.payment);
    final paymentSummary = order.isCashPayment && order.paymentStatus == 'pending'
        ? paymentMethod
        : '$paymentMethod · $paymentStatus';
    final deliveryAddressLine = _deliveryAddressLine(order.deliveryAddress);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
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
                      Row(
                        children: [
                          const Icon(Icons.bolt_rounded, size: 18, color: JovxColors.emerald),
                          const SizedBox(width: 5),
                          Text(
                            'طلب نشط',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: JovxColors.emerald,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.orderNumber,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      if (order.date != null)
                        Text(
                          _dateTime(order.date!.toLocal()),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                StoreStatusPill(status: primarySub?.status ?? order.status),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.payments_outlined, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(paymentSummary)),
              ],
            ),
            if (primarySub?.method == 'delivery' && deliveryAddressLine.isNotEmpty) ...[
              const SizedBox(height: 8),
              _AddressBanner(text: deliveryAddressLine),
            ],
            if (readyForPickup) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(JovxSpacing.sm),
                decoration: BoxDecoration(
                  color: JovxColors.mintSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shopping_bag_outlined),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'طلبك جاهز للاستلام من ${primarySub?.seller ?? 'الشريك'}.',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 26),
            if (primarySub != null && primarySub.status != 'cancelled')
              _OrderProgress(status: primarySub.status),
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('المنتجات', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              ...order.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Text('${item.qty} ×'),
                      const SizedBox(width: 7),
                      Expanded(child: Text(item.displayName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text(storeMoney(item.lineTotal)),
                    ],
                  ),
                ),
              ),
              const Divider(height: 24),
            ],
            ...order.subOrders.map(
              (sub) => _SubOrderBlock(sub: sub, order: order, store: store),
            ),
            _OrderTotalRow(order: order),
            if (order.cancellable) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                onPressed: busy ? null : onCancel,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('إلغاء الطلب'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactOrderCard extends StatelessWidget {
  final StoreOrder order;
  final VoidCallback onTap;

  const _CompactOrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primarySub = order.subOrders.isEmpty ? null : order.subOrders.first;
    final status = primarySub?.status ?? order.status;
    final seller = primarySub?.seller ?? (order.items.isEmpty ? 'JOVX Store' : order.items.first.seller);
    final itemCount = order.items.fold<int>(0, (sum, item) => sum + item.qty);
    final method = primarySub?.method ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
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
                          order.orderNumber,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (order.date != null)
                          Text(
                            _dateTime(order.date!.toLocal()),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  StoreStatusPill(status: status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    method.isEmpty ? Icons.storefront_outlined : fulfillmentIcon(method),
                    size: 20,
                    color: JovxColors.emerald,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          seller.isEmpty ? 'JOVX Store' : seller,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '$itemCount ${itemCount == 1 ? 'منتج' : 'منتجات'}${method.isEmpty ? '' : ' · ${fulfillmentLabel(method)}'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    storeMoney(order.total),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    _isCancelledOrder(order) ? 'تفاصيل الطلب الملغي' : 'عرض تفاصيل الطلب',
                    style: const TextStyle(
                      color: JovxColors.emerald,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.chevron_left_rounded, color: JovxColors.emerald),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderDetailsSheet extends StatelessWidget {
  final StoreOrder order;
  final JovxStoreController store;
  final ScrollController scrollController;

  const _OrderDetailsSheet({
    required this.order,
    required this.store,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final primarySub = order.subOrders.isEmpty ? null : order.subOrders.first;
    final status = primarySub?.status ?? order.status;
    final paymentMethod = storePaymentMethodLabel(order.payment);
    final paymentStatus = storePaymentStatusLabel(order.paymentStatus, method: order.payment);
    final paymentSummary = order.isCashPayment && order.paymentStatus == 'pending'
        ? paymentMethod
        : '$paymentMethod · $paymentStatus';
    final address = _deliveryAddressLine(order.deliveryAddress);

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'تفاصيل الطلب',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    order.orderNumber,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            StoreStatusPill(status: status),
          ],
        ),
        if (order.date != null) ...[
          const SizedBox(height: 4),
          Text(_dateTime(order.date!.toLocal()), style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const Icon(Icons.payments_outlined),
              const SizedBox(width: 9),
              Expanded(child: Text(paymentSummary)),
            ],
          ),
        ),
        if (address.isNotEmpty) ...[
          const SizedBox(height: 10),
          _AddressBanner(text: address),
        ],
        if (!_isCancelledOrder(order) && primarySub != null) ...[
          const SizedBox(height: 18),
          _OrderProgress(status: primarySub.status),
        ],
        const SizedBox(height: 20),
        const Text('المنتجات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...order.items.map(
          (item) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Text('${item.qty} ×', style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                Expanded(child: Text(item.displayName)),
                const SizedBox(width: 8),
                Text(storeMoney(item.lineTotal), style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        const Divider(height: 28),
        const Text('حالة الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...order.subOrders.map(
          (sub) => _SubOrderBlock(sub: sub, order: order, store: store),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(JovxSpacing.md),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              if (order.hasCancelledParts) const Text('أُلغي جزء من الطلب. الإجمالي أدناه للجزء المتبقي فقط.'),
              _MoneyLine(label: 'المنتجات', value: order.itemsTotal),
              if (order.deliveryTotal > 0) ...[
                const SizedBox(height: 8),
                _MoneyLine(label: 'رسوم الطلب', value: order.deliveryTotal),
              ],
              const Divider(height: 24),
              Row(
                children: [
                  const Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                  const Spacer(),
                  Text(storeMoney(order.total), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
                ],
              ),
              if (order.savingsTotal > 0 && !_isCancelledOrder(order)) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 18, color: JovxColors.emerald),
                    const SizedBox(width: 6),
                    Text(
                      _isCompletedOrder(order)
                          ? 'وفّرت ${storeMoney(order.savingsTotal)}'
                          : 'توفير متوقع ${storeMoney(order.savingsTotal)}',
                      style: const TextStyle(color: JovxColors.emerald, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AddressBanner extends StatelessWidget {
  final String text;
  const _AddressBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: JovxColors.mintSoft.withValues(alpha: .62),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, size: 18, color: JovxColors.emerald),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: JovxColors.evergreen,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubOrderBlock extends StatelessWidget {
  final StoreSubOrder sub;
  final StoreOrder order;
  final JovxStoreController store;

  const _SubOrderBlock({required this.sub, required this.order, required this.store});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(JovxSpacing.sm),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(JovxRadii.md),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(sub.seller, style: const TextStyle(fontWeight: FontWeight.w700))),
              StoreStatusPill(status: sub.status),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(fulfillmentIcon(sub.method), size: 18),
                  const SizedBox(width: 5),
                  Text(fulfillmentLabel(sub.method)),
                ],
              ),
              Text(storeMoney(sub.total)),
            ],
          ),
          if (sub.method == 'pickup' && sub.status == 'ready')
            TextButton.icon(
              icon: const Icon(Icons.pin_outlined),
              label: const Text('رمز الاستلام من الفرع'),
              onPressed: () async {
                try {
                  final result = await store.deliveryRepository.handoffCode(sub.id);
                  if (!context.mounted) return;
                  await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
                    title: const Text('رمز الاستلام من الفرع'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('${result['code'] ?? ''}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
                      const Text('أعطِ الرمز لموظف الفرع بعد استلام طلبك.'),
                    ]),
                    actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('تم'))],
                  ));
                } catch (_) {
                  if (context.mounted) showJovxSnack(context, 'تعذر عرض رمز الاستلام. حاول مجددًا.');
                }
              },
            ),
          if (sub.pointsAwarded && sub.pointsAmount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded, size: 18),
                  const SizedBox(width: 5),
                  Text('+${sub.pointsAmount} نقطة'),
                ],
              ),
            ),
          if (sub.savingsAwarded && sub.savingsAmount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_outlined, size: 18),
                  const SizedBox(width: 5),
                  Text('وفّرت ${storeMoney(sub.savingsAmount)}'),
                ],
              ),
            )
          else if (!sub.savingsAwarded &&
              sub.savingsTotal > 0 &&
              sub.status != 'cancelled' &&
              order.status != 'cancelled')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'توفير متوقع ${storeMoney(sub.savingsTotal)} بعد التسليم',
                style: const TextStyle(color: JovxColors.emerald),
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderTotalRow extends StatelessWidget {
  final StoreOrder order;
  const _OrderTotalRow({required this.order});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('الإجمالي'),
        Text(
          storeMoney(order.total),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _MoneyLine extends StatelessWidget {
  final String label;
  final int value;
  const _MoneyLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label),
        const Spacer(),
        Text(storeMoney(value), style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

bool _isCancelledOrder(StoreOrder order) {
  if (order.status == 'cancelled') return true;
  return order.subOrders.isNotEmpty && order.subOrders.every((sub) => sub.status == 'cancelled');
}

bool _isCompletedOrder(StoreOrder order) {
  if (_isCancelledOrder(order)) return false;
  if (order.status == 'completed') return true;
  if (order.subOrders.isEmpty) return false;
  return order.subOrders.every((sub) => sub.status == 'completed' || sub.status == 'delivered');
}

bool _isActiveOrder(StoreOrder order) => !_isCancelledOrder(order) && !_isCompletedOrder(order);

class _OrderProgress extends StatelessWidget {
  final String status;

  const _OrderProgress({
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    const steps = <(String, String, IconData)>[
      (
        'accepted',
        'مقبول',
        Icons.check_circle_outline,
      ),
      (
        'preparing',
        'تجهيز',
        Icons.local_cafe_outlined,
      ),
      (
        'ready',
        'جاهز',
        Icons.shopping_bag_outlined,
      ),
      (
        'completed',
        'تم',
        Icons.verified_outlined,
      ),
    ];

    final currentIndex = switch (status) {
      'pending' => -1,
      'accepted' => 0,
      'preparing' => 1,
      'ready' => 2,
      'out_for_delivery' => 2,
      'completed' => 3,
      _ => -1,
    };

    return Row(
      children: List.generate(
        steps.length,
        (index) {
          final step = steps[index];
          final active = index <= currentIndex;

          return Expanded(
            child: Column(
              children: [
                Icon(
                  step.$3,
                  color: active
                      ? JovxColors.emerald
                      : JovxColors.gray.withValues(alpha: .62),
                ),
                const SizedBox(height: 4),
                Text(
                  step.$2,
                  style: TextStyle(
                    color: active
                        ? JovxColors.ink
                        : JovxColors.gray.withValues(alpha: .82),
                    fontSize: 11,
                    fontWeight: active
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _deliveryAddressLine(Map<String, dynamic> address) {
  final parts = [
    (address['city'] ?? '').toString().trim(),
    (address['area'] ?? '').toString().trim(),
    (address['street'] ?? '').toString().trim(),
  ].where((part) => part.isNotEmpty).toList();
  return parts.join(' · ');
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

