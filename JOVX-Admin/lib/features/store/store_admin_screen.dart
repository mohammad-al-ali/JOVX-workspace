import '../../core/state/coalesced_refresh.dart';
import 'order_actions.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_load_problem.dart';
import '../../widgets/admin_catalog_browser.dart';
import '../../widgets/admin_weekly_records.dart';
import 'jovx_product_editor_screen.dart';
import 'store_catalog_management.dart';
import 'store_syp.dart';
import 'store_product_review_screen.dart';
import 'store_product_summary.dart';

class StoreAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  final String role;
  final int initialTabIndex;
  final String section;

  const StoreAdminScreen({
    super.key,
    required this.repository,
    required this.role,
    this.initialTabIndex = 0,
    this.section = 'all',
  });

  @override
  State<StoreAdminScreen> createState() => StoreAdminScreenState();
}

class StoreAdminScreenState extends State<StoreAdminScreen> {
  late int selected;
  final snapshots = <int, Map<String, dynamic>>{};
  final pending = <int, Future<void>>{};
  final errors = <int, String>{};
  final refreshQueues = <int, CoalescedRefresh>{};
  bool get canManage => AdminCapabilities.forRole(
    widget.role,
  ).allows(AdminCapability.storeCatalog);
  @override
  void initState() {
    super.initState();
    selected = canManage ? widget.initialTabIndex.clamp(0, 1) : 0;
    unawaited(load());
  }

  @override
  void didUpdateWidget(covariant StoreAdminScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      selected = canManage ? widget.initialTabIndex.clamp(0, 1) : 0;
      unawaited(load());
    }
  }

  Future<void> _fetch(int index) async {
    try {
      final data = await switch (index) {
        0 => widget.repository.store(section: widget.section),
        _ => widget.repository.inventory(section: widget.section),
      };
      if (!mounted) return;
      snapshots[index] = data;
      errors.remove(index);
    } catch (e) {
      if (mounted) {
        errors[index] = e is AdminApiException
            ? adminErrorText(e)
            : 'تعذر تحميل البيانات. حاول مجددًا.';
      }
    }
  }

  Future<void> load() {
    final index = selected;
    final queue = refreshQueues.putIfAbsent(index, CoalescedRefresh.new);
    return queue.run(() async {
      if (!mounted) return;
      final task = _fetch(index);
      pending[index] = task;
      setState(() {});
      await task;
      if (identical(pending[index], task)) pending.remove(index);
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = snapshots[selected];
    final error = errors[selected];
    final loading = pending.containsKey(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canManage)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                for (final entry in const {0: 'المنتجات', 1: 'المخزون'}.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: selected == entry.key,
                      onSelected: (_) {
                        if (selected == entry.key) return;
                        setState(() => selected = entry.key);
                        unawaited(load());
                      },
                    ),
                  ),
              ],
            ),
          ),
        if (error != null && data != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Text('تعذر تحديث بيانات المتجر. $error'),
                TextButton(
                  onPressed: loading ? null : load,
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        if (loading && data != null) const LinearProgressIndicator(),
        Expanded(
          child: data == null
              ? (error == null || loading
                    ? const Center(child: CircularProgressIndicator())
                    : AdminLoadProblem(message: error, onRetry: load))
              : AbsorbPointer(
                  absorbing: loading || error != null,
                  child: switch (selected) {
                    0 => _ProductsTab(
                      section: widget.section,
                      repository: widget.repository,
                      role: widget.role,
                      data: data,
                      onRefresh: load,
                    ),
                    _ => _InventoryTab(
                      repository: widget.repository,
                      data: data,
                      onRefresh: load,
                    ),
                  },
                ),
        ),
      ],
    );
  }
}

class StoreOrdersScreen extends StatefulWidget {
  final AdminRepository repository;

  final String section;
  const StoreOrdersScreen({
    super.key,
    required this.repository,
    this.section = 'all',
  });

  @override
  State<StoreOrdersScreen> createState() => _StoreOrdersScreenState();
}

class _StoreOrdersScreenState extends State<StoreOrdersScreen> {
  Map<String, dynamic> data = const {};
  bool loading = true;
  String error = '';
  bool loadingOlder = false;
  int _revision = 0;

  Future<void> loadOlder() async {
    if (loadingOlder || loading) return;
    final revision = _revision;
    setState(() => loadingOlder = true);
    try {
      final existing = mapList(data['orders']);
      final page = await widget.repository.olderOrders(
        existing.length,
        section: widget.section,
      );
      if (!mounted || revision != _revision) return;
      data = {
        ...page,
        'orders': [
          ...existing,
          ...mapList(
            page['orders'],
          ).where((p) => !existing.any((o) => o['id'] == p['id'])),
        ],
      };
      error = '';
    } catch (e) {
      if (mounted && revision == _revision) error = e is AdminApiException ? adminErrorText(e) : 'تعذر تحميل الطلبات.';
    } finally {
      if (mounted) setState(() => loadingOlder = false);
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (!mounted) return;
    final revision = ++_revision;
    setState(() => loading = true);
    try {
      final result = await widget.repository.orders(section: widget.section);
      if (!mounted || revision != _revision) return;
      data = result;
      error = '';
    } catch (e) {
      if (mounted && revision == _revision) error = e is AdminApiException ? adminErrorText(e) : 'تعذر تحميل الطلبات.';
    } finally {
      if (mounted && revision == _revision) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error.isNotEmpty && mapList(data['orders']).isEmpty) {
      return RefreshIndicator(
        onRefresh: load,
        child: ListView(children: [EmptyState(error)]),
      );
    }
    return Column(
      children: [
        if (error.isNotEmpty)
          MaterialBanner(
            content: Text('تعذر تحديث الطلبات. $error'),
            actions: [
              TextButton(onPressed: load, child: const Text('إعادة المحاولة')),
            ],
          ),
        Expanded(
          child: StoreOrderQueue(
            repository: widget.repository,
            data: {...data, 'orders': mapList(data['orders']).where((r) => !const {'completed','delivered','cancelled','refunded'}.contains(r['status'])).toList()},
            activeOnly: true,
            onRefresh: load,
          ),
        ),
        if (data['has_more'] == true)
          TextButton(
            onPressed: loadingOlder ? null : loadOlder,
            child: Text(loadingOlder ? 'جارٍ التحميل…' : 'طلبات أقدم'),
          ),
      ],
    );
  }
}

class _ProductsTab extends StatelessWidget {
  final AdminRepository repository;
  final String role;
  final String section;
  final Map<String, dynamic> data;
  final Future<void> Function() onRefresh;

  const _ProductsTab({
    required this.repository,
    required this.role,
    required this.section,
    required this.data,
    required this.onRefresh,
  });

  bool get canManage =>
      AdminCapabilities.forRole(role).allows(AdminCapability.storeCatalog);

  Map<String, dynamic>? get jovxSeller {
    final sellers = mapList(data['sellers']);
    for (final seller in sellers) {
      if (s(seller['seller_type']) == 'jovx') {
        return seller;
      }
    }
    return null;
  }

  Future<void> openEditor(
    BuildContext context, {
    Map<String, dynamic>? product,
    bool rewardOnly = false,
  }) async {
    final seller = jovxSeller;
    if (seller == null) {
      showAdminSnack(context, 'لا يوجد بائع JOVX داخلي فعال.', error: true);
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JovxProductEditorScreen(
          repository: repository,
          sellerId: s(seller['id']),
          initialProduct: product,
          initialRewardOnly: rewardOnly,
        ),
      ),
    );

    await onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    return AdminCatalogBrowser(
      rows: mapList(
        data['products'],
      ).where((p) => mapOf(p['specs'])['admin_removed_at'] == null).toList(),
      onRefresh: onRefresh,
      emptyMessage: 'لا توجد منتجات بعد.',
      statusLabels: const {
        'published': 'منشورة',
        'draft': 'مسودة',
        'archived': 'مؤرشفة',
      },
      searchText: (p) =>
          '${s(p['name'])} ${s(p['code'])} ${s(p['seller_name'])}',
      categoryOf: (p) => s(p['category'], 'منتجات أخرى'),
      actions: [
        if (canManage) ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.category_outlined),
            label: const Text('إدارة المنتجات والتصنيفات'),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StoreCatalogManagementScreen(
                    repository: repository,
                    section: section,
                  ),
                ),
              );
              await onRefresh();
            },
          ),
          if (section != 'general')
            FilledButton.icon(
              onPressed: () => openEditor(context, rewardOnly: true),
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('إضافة منتج بالنقاط'),
            ),
          if (section != 'points')
            FilledButton.icon(
              onPressed: () => openEditor(context),
              icon: const Icon(Icons.add),
              label: const Text('إضافة منتج للمتجر العام'),
            ),
        ],
      ],
      itemBuilder: (p) {
        final internal = s(p['seller_type']) == 'jovx';
        final points = b(mapOf(p['specs'])['reward_only']);
        return Card(
          margin: const EdgeInsets.only(bottom: 9),
          child: ListTile(
            onTap: canManage && internal
                ? () => openEditor(context, product: p, rewardOnly: points)
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoreProductReviewScreen(product: p),
                    ),
                  ),
            leading: StoreProductThumbnail(product: p, size: 48),
            title: Text(
              s(p['name']),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (points)
                  Text('${number(p['points_price'])} نقطة')
                else
                  StoreProductPrices(product: p),
                if (s(p['seller_name']).isNotEmpty) Text(s(p['seller_name'])),
                Text('المخزون: ${number(p['stock_qty'])}'),
                const SizedBox(height: 4),
                AdminStatusChip(s(p['status'])),
              ],
            ),
            trailing: const Icon(Icons.chevron_left),
          ),
        );
      },
    );
  }
}

/// Shared fulfillment actions; Home displays active orders without a weekly fold.
class StoreOrderQueue extends StatefulWidget {
  final AdminRepository repository;
  final Map<String, dynamic> data;
  final Future<void> Function() onRefresh;
  final bool activeOnly;
  final String emptyMessage;
  const StoreOrderQueue({
    super.key,
    required this.repository,
    required this.data,
    required this.onRefresh,
    this.activeOnly = false,
    this.emptyMessage = 'لا توجد طلبات ضمن هذه التصفية',
  });

  @override
  State<StoreOrderQueue> createState() => _StoreOrderQueueState();
}

class _StoreOrderQueueState extends State<StoreOrderQueue> {
  final Set<String> _busy = {};
  AdminRepository get repository => widget.repository;
  Map<String, dynamic> get data => widget.data;
  bool get activeOnly => widget.activeOnly;
  Future<void> Function() get onRefresh => widget.onRefresh;

  String paymentMethodLabel(String value) => switch (value) {
    'points' => 'الدفع بالنقاط',
    'cash_on_pickup' => 'الدفع عند الاستلام',
    'cash_on_delivery' => 'الدفع عند الاستلام',
    _ => value.isEmpty ? 'طريقة الدفع غير محددة' : value,
  };

  String paymentStatusLabel(String value) => switch (value) {
    'pending' => 'بانتظار التحصيل',
    'confirmed' => 'تم التحصيل',
    'failed' => 'فشل الدفع',
    'refunded' => 'مسترد',
    _ => value.isEmpty ? 'حالة الدفع غير محددة' : value,
  };

  Future<void> changeStatus(Map<String, dynamic> sub, String step) async {
    final id = s(sub['id']);
    if (_busy.contains(id)) return;
    setState(() => _busy.add(id));
    try {
      var reason = '';
      if (s(sub['seller_type']) == 'partner') {
        final value = await partnerInterventionReason(context, s(sub['seller_name'], 'الشريك'), step);
        if (value == null || !mounted) return;
        reason = value;
      } else if (step == 'cancelled') {
        final value = await orderCancellationReason(context);
        if (value == null || !mounted) return;
        reason = value;
      }
      final result = await repository.orderStep(id, step, reason: reason);
      if (!mounted) return;
      if (step == 'accepted') await openOrderArchive(context, result);
      if (mounted) {
        showAdminSnack(
          context,
          step == 'accepted'
              ? 'تم تأكيد الطلب وإشعار الزبون. أرسل رسالة الأرشفة من واتساب.'
              : '${orderStepLabel(step)} · تم تحديث الطلب',
        );
      }
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      try {
        await onRefresh();
      } catch (_) {
        if (mounted) {
          showAdminSnack(
            context,
            'تعذر تحديث القائمة؛ أعد المزامنة لمعرفة حالة الطلب.',
            error: true,
          );
        }
      }
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> archive(Map<String, dynamic> sub) async {
    final id = s(sub['id']);
    if (_busy.contains(id)) return;
    setState(() => _busy.add(id));
    try {
      final draft = await repository.orderArchive(id);
      if (mounted) await openOrderArchive(context, draft);
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = mapList(data['orders']).where((o) => mapList(o['suborders']).any((s) => s['seller_type'] != 'partner')).toList();
    Widget orderBuilder(BuildContext context, int index) {
      final o = rows[index];
      final subs = mapList(o['suborders']).where((s) => s['seller_type'] != 'partner').toList();
      final customer = mapOf(o['customer']);
      final address = mapOf(o['delivery_address']);
      final customerName = s(
        customer['full_name'],
        s(address['name'], 'عضو JOVX'),
      );
      final customerPhone = s(customer['phone'], s(address['phone']));
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ExpansionTile(
          title: Text(
            s(o['order_number']),
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 5),
              Text(customerName),
              if (customerPhone.isNotEmpty)
                Text(customerPhone, textDirection: TextDirection.ltr),
              Text(
                '${o['money_scale'] == 1 ? storeMoney(o['total_syp']) : money(o['total_syp'])} · ${paymentMethodLabel(s(o['payment_method']))}',
              ),
              Text(
                dateTimeText(o['created_at']),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 5),
              AdminStatusChip(
                s(o['status']),
                label: s(o['status']) == 'pending' ? 'بانتظار التأكيد' : null,
              ),
              if (o['has_cancelled_parts'] == true)
                const Text('أُلغي جزء من الطلب؛ المبلغ للجزء المتبقي.'),
            ],
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.payments_outlined, size: 18),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${paymentMethodLabel(s(o['payment_method']))} · ${paymentStatusLabel(s(o['payment_status']))}',
                    ),
                  ),
                ],
              ),
            ),
            ...subs.map((sub) {
              final st = s(sub['status']);
              final method = s(
                sub['fulfillment_method'],
                s(sub['fulfillment'], s(sub['method'], 'pickup')),
              );
              final partnerOrder = s(sub['seller_type']) == 'partner';
              final next = nextOrderStep(st, method);
              final busy = _busy.contains(s(sub['id']));
              final canCancel = !{'completed', 'cancelled'}.contains(st);
              final items = mapList(sub['items']);
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s(sub['seller_name'], 'بائع'),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        AdminStatusChip(
                          st,
                          label: st == 'pending' ? 'بانتظار التأكيد' : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${method == 'delivery'
                          ? 'توصيل'
                          : method == 'digital'
                          ? 'رقمي'
                          : 'استلام من الفرع'} · ${o['money_scale'] == 1 ? storeMoney(sub['total_syp']) : money(sub['total_syp'])}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (items.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ...items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Text('${i(item['qty'])} ×'),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  s(item['product_name_snapshot'], 'منتج'),
                                ),
                              ),
                              Text(
                                o['money_scale'] == 1
                                    ? storeMoney(item['line_total_syp'])
                                    : money(item['line_total_syp']),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (partnerOrder && canCancel) ...[
                      const SizedBox(height: 10),
                      Text(
                        st == 'pending'
                            ? 'بانتظار قبول الشريك · الطلب متاح في حسابه ضمن طلبات المتجر.'
                            : 'التنفيذ لدى الشريك · دور الإدارة متابعة الطلب والتدخل عند الحاجة.',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        sub['partner_routing_checked'] != true
                            ? 'تعذر التحقق من جاهزية إشعارات الشريك؛ أعد المزامنة.'
                            : sub['partner_account_ready'] != true
                            ? 'لا يوجد حساب شريك فعّال لاستلام الطلب. راجع حسابات الشريك.'
                            : sub['partner_device_ready'] != true
                            ? 'تنبيه: لا يوجد جهاز للشريك مفعّل للإشعارات. يجب الدخول بحسابه في وضع الشريك وتفعيل الإشعارات؛ الطلب موجود في قائمته.'
                            : 'يوجد جهاز للشريك مسجّل للإشعارات. هذا لا يثبت أنه قرأ الطلب أو قبله.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (next != null && partnerOrder)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: OutlinedButton.icon(
                          onPressed: busy ? null : () => changeStatus(sub, next),
                          icon: const Icon(Icons.support_agent),
                          label: Text('تدخل إداري · ${orderStepLabel(next)}'),
                        ),
                      ),
                    if (next != null && !partnerOrder)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: FilledButton(
                          onPressed: busy
                              ? null
                              : () => changeStatus(sub, next),
                          child: Text(orderStepLabel(next)),
                        ),
                      ),
                    if (next == 'completed')
                      const Text(
                        'اضغط بعد تسليم الطلب فعليًا وتحصيل المبلغ المستحق.',
                        style: TextStyle(fontSize: 12),
                      ),
                    if (st != 'pending' &&
                        st != 'awaiting_payment' &&
                        st != 'cancelled')
                      TextButton.icon(
                        onPressed: busy ? null : () => archive(sub),
                        icon: const Icon(Icons.chat_outlined),
                        label: const Text('إعادة فتح رسالة الأرشفة'),
                      ),
                    if (canCancel)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: busy
                              ? null
                              : () => changeStatus(sub, 'cancelled'),
                          child: Text(partnerOrder ? 'إلغاء بتدخل إداري' : 'إلغاء الطلب'),
                        ),
                      ),
                    if (busy) const LinearProgressIndicator(),
                  ],
                ),
              );
            }),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: rows.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [EmptyState(widget.emptyMessage)],
            )
          : activeOnly
          ? ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              itemCount: rows.length,
              itemBuilder: orderBuilder,
            )
          : AdminWeeklyList(
              rows: rows,
              storageKey: 'store-orders',
              needsAction: (row) => !const {
                'delivered',
                'completed',
                'cancelled',
                'refunded',
              }.contains(row['status']),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              itemBuilder: orderBuilder,
            ),
    );
  }
}

class _InventoryTab extends StatelessWidget {
  const _InventoryTab({
    required this.repository,
    required this.data,
    required this.onRefresh,
  });
  final AdminRepository repository;
  final Map<String, dynamic> data;
  final Future<void> Function() onRefresh;
  Future<void> edit(BuildContext context, Map<String, dynamic> product) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _StockDialog(repository: repository, product: product),
    );
    if (saved == true && context.mounted) await onRefresh();
  }

  @override
  Widget build(BuildContext context) => AdminCatalogBrowser(
    rows: mapList(
      data['products'],
    ).where((p) => mapOf(p['specs'])['admin_removed_at'] == null).toList(),
    onRefresh: onRefresh,
    emptyMessage: 'لا توجد منتجات',
    statusLabels: const {},
    searchText: (p) => '${s(p['name'])} ${s(p['code'])} ${s(p['seller_name'])}',
    categoryOf: (p) =>
        s(p['seller_type']) == 'jovx' ? 'منتجات JOVX' : 'منتجات الشركاء',
    itemBuilder: (p) => Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        onTap: s(p['seller_type']) == 'jovx' ? () => edit(context, p) : null,
        title: Text(
          s(p['name']),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المخزون: ${number(p['stock_qty'])}'),
            if (s(p['seller_name']).isNotEmpty) Text(s(p['seller_name'])),
            Text(
              s(p['seller_type']) == 'jovx'
                  ? 'اضغط لتعديل الكمية'
                  : 'يديره الشريك من حسابه',
            ),
          ],
        ),
        trailing: s(p['seller_type']) == 'jovx'
            ? const Icon(Icons.edit_outlined)
            : null,
      ),
    ),
  );
}

class _StockDialog extends StatefulWidget {
  const _StockDialog({required this.repository, required this.product});
  final AdminRepository repository;
  final Map<String, dynamic> product;
  @override
  State<_StockDialog> createState() => _StockDialogState();
}

class _StockDialogState extends State<_StockDialog> {
  late final stock = TextEditingController(
    text: i(widget.product['stock_qty']).toString(),
  );
  bool busy = false;
  String error = '';
  @override
  void dispose() {
    stock.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    final text = catalogSearchText(stock.text);
    final quantity = int.tryParse(text);
    if (!RegExp(r'^\d+$').hasMatch(text) || quantity == null || quantity < 0) {
      setState(() => error = 'أدخل كمية صحيحة، صفر أو أكثر.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.repository.setStock(s(widget.product['id']), quantity);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is AdminApiException
              ? adminErrorText(e)
              : 'تعذر حفظ الكمية. حاول مجددًا.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(s(widget.product['name'])),
      content: SingleChildScrollView(
        child: TextField(
          controller: stock,
          enabled: !busy,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'المخزون الجديد',
            helperText: 'العدد الكلي المتوفر، وليس الكمية المضافة.',
            errorText: error.isEmpty ? null : error,
            errorMaxLines: 3,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: const Text('رجوع'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'جارٍ الحفظ…' : 'حفظ'),
        ),
      ],
    ),
  );
}
