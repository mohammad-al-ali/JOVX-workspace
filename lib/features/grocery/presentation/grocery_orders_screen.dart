import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/widgets/order_week_selector.dart';
import '../../../core/widgets/order_week_cards.dart';
import '../../../core/storage/session_store.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/utils/jovx_currency.dart';
import '../data/grocery_repository.dart';
import '../domain/grocery_models.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/widgets/jovx_status_pill.dart';

class GroceryOrdersScreen extends StatefulWidget {
  final bool embedded;
  final GroceryRepository? repository;
  const GroceryOrdersScreen({super.key, this.embedded=false, this.repository});

  @override
  State<GroceryOrdersScreen> createState() => _GroceryOrdersScreenState();
}

class _GroceryOrdersScreenState extends State<GroceryOrdersScreen> with WidgetsBindingObserver {
  late final GroceryRepository repository = widget.repository ?? GroceryRepository();
  List<GroceryOrder> orders = const [];
  bool loading = true;
  String error = '';
  String busySubstitution = '';
  int _weekOffset = 0;
  int _request = 0;
  bool _appForeground = true;
  bool _refreshInFlight = false;
  bool _loadingOlder = false;
  bool _hasMore = false;
  String? _identity;

  void _identityChanged() {
    if (!mounted || _identity == SessionManager.instance.memberIdentity) return;
    _identity = SessionManager.instance.memberIdentity;
    setState(() { _weekOffset = 0; orders = const []; _hasMore=false; _loadingOlder=false; error=''; busySubstitution=''; });
    unawaited(_load());
  }

  @override
  void initState() {
    super.initState();
    _identity = SessionManager.instance.memberIdentity;
    SessionManager.instance.addMemberIdentityListener(_identityChanged);
    WidgetsBinding.instance.addObserver(this);
    _load();

  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appForeground = state == AppLifecycleState.resumed;
    if (_appForeground) unawaited(_silentRefresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SessionManager.instance.removeMemberIdentityListener(_identityChanged);
    _request++;
    super.dispose();
  }

  Future<void> _silentRefresh() async {
    if (!_appForeground || _refreshInFlight || loading || _loadingOlder) return;
    final identity = _identity;
    final request = ++_request;
    _refreshInFlight = true;
    try {
      final rows = await repository.orders(weekOffset: _weekOffset);
      if (mounted && identity == _identity && request == _request) setState(() { orders = rows; _hasMore=rows.length==50; });
    } catch (_) {
      // Push/poll fallback is best-effort; preserve the last good order snapshot.
    } finally {
      _refreshInFlight = false;
    }
  }

  GroceryOrder? _orderById(String id) {
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  GrocerySubstitution? _substitutionById(String id) {
    for (final order in orders) {
      for (final sub in order.substitutions) {
        if (sub.id == id) return sub;
      }
    }
    return null;
  }

  Future<void> _load() async {
    if (!mounted) return;
    final identity = _identity;
    final request = ++_request;
    setState(() {
      loading = true;
      _loadingOlder = false;
      error = '';
    });
    try {
      final rows = await repository.orders(weekOffset: _weekOffset);
      if (!mounted || identity != _identity || request != _request) return;
      setState(() {
        orders = rows;
        _hasMore = rows.length == 50;
        loading = false;
      });
    } on JovxApiException catch (e) {
      if (!mounted || identity != _identity || request != _request) return;
      setState(() {
        error = 'تعذر تحميل الطلبات (${e.code}).';
        loading = false;
      });
    } catch (_) {
      if (!mounted || identity != _identity || request != _request) return;
      setState(() {
        error = 'تعذر تحميل الطلبات.';
        loading = false;
      });
    }
  }

  Future<void> _loadOlder() async {
    if (loading || _loadingOlder || !_hasMore) return;
    final identity = _identity;
    final request = ++_request;
    setState(() => _loadingOlder = true);
    try {
      final page = await repository.orders(offset: orders.length, weekOffset: _weekOffset);
      if (!mounted || identity != _identity || request != _request) return;
      setState(() {
        orders = [...orders, ...page.where((p) => !orders.any((o) => o.id == p.id))];
        _hasMore = page.length == 50;
      });
    } catch (_) {
      if (mounted && identity == _identity && request == _request) showJovxSnack(context, 'تعذر تحميل الطلبات الأقدم. حاول مجددًا.');
    } finally {
      if (mounted && identity == _identity && request == _request) setState(() => _loadingOlder = false);
    }
  }

  Future<void> _decide(GrocerySubstitution substitution, bool accept) async {
    setState(() => busySubstitution = substitution.id);
    try {
      await repository.decideSubstitution(substitution.id, accept: accept);
      await _load();
    } on JovxApiException catch (e) {
      await _silentRefresh();
      final latest = _substitutionById(substitution.id);
      if (latest != null && (accept ? ['customer_accepted','applied'].contains(latest.status) : latest.status=='rejected')) return;
      if (!mounted) return;
      showJovxSnack(context, e.code == 'NETWORK_TIMEOUT' || e.code == 'NETWORK_ERROR'
              ? 'انقطع الاتصال. حدثنا الطلب من السيرفر؛ تحقق من حالة البديل قبل إعادة الضغط.'
              : e.code == 'substitution_quote_changed'
                  ? 'تغير سعر البديل أو تفاصيله. اطلب من المتجر عرضًا جديدًا قبل الموافقة.'
                  : 'تعذر تحديث البديل (${e.code}).');
    } finally {
      if (mounted) setState(() => busySubstitution = '');
    }
  }

  Future<void> _cancel(GroceryOrder order) async {
    final allowed = ['placed', 'confirmed', 'awaiting_substitution'].contains(order.status);
    if (!allowed) return;
    final confirm = await showJovxConfirm(context, title: 'إلغاء الطلب؟', body: 'سيتم فك حجز المنتجات للطلب ${order.orderNumber}.', confirmText: 'إلغاء الطلب', cancelText: 'رجوع');
    if (confirm != true) return;
    try {
      await repository.cancelOrder(order.id, reason: 'member_cancelled');
      await _load();
    } on JovxApiException catch (e) {
      await _silentRefresh();
      if (_orderById(order.id)?.status == 'cancelled') return;
      if (!mounted) return;
      showJovxSnack(context, e.code == 'NETWORK_TIMEOUT' || e.code == 'NETWORK_ERROR'
              ? 'انقطع الاتصال. حدثنا حالة الطلب من السيرفر؛ تحقق قبل إعادة الإلغاء.'
              : 'تعذر إلغاء الطلب (${e.code}).');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JovxColors.paleCanvas,
      appBar: widget.embedded ? null : AppBar(title: const Text('طلبات دكان الحارة')),
      body: Column(children: [
        OrderWeekSelector(offset: _weekOffset, busy: loading || _loadingOlder, onChanged: (value) {
          setState(() { _weekOffset = value; orders = const []; _hasMore = false; });
          unawaited(_load());
        }),
        Expanded(child: RefreshIndicator(
        onRefresh: _load,
        child: loading
            ? ListView(
                physics: AlwaysScrollableScrollPhysics(),
                children: [SizedBox(height: 220), Center(child: CircularProgressIndicator())],
              )
            : error.isNotEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(28),
                    children: [
                      const SizedBox(height: 120),
                      const Icon(Icons.cloud_off_outlined, size: 54, color: JovxColors.emerald),
                      const SizedBox(height: 12),
                      Text(error, textAlign: TextAlign.center),
                    ],
                  )
                : orders.isEmpty
                    ? ListView(
                        physics: AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.all(28),
                        children: [
                          SizedBox(height: 120),
                          Icon(Icons.receipt_long_outlined, size: 54, color: JovxColors.emerald),
                          SizedBox(height: 12),
                          Text('لا توجد طلبات في هذا الأسبوع. جرّب الأسبوع السابق.', textAlign: TextAlign.center),
                        ],
                      )
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                        children: [
                          ...orderWeekCards<GroceryOrder>(
                            orders: orders, dateOf: (order) => order.createdAt,
                            storageKey: 'grocery-orders-$_identity-$_weekOffset',
                            buildOrder: (order) => _OrderCard(
                              order: order, busySubstitution: busySubstitution,
                              onDecision: _decide, onCancel: () => _cancel(order),
                            ),
                          ),
                          if (_hasMore) TextButton(
                            onPressed: _loadingOlder ? null : _loadOlder,
                            child: Text(_loadingOlder ? 'جارٍ التحميل…' : 'المزيد من طلبات الأسبوع'),
                          ),
                        ],
                      ),
      )),
      ]),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final GroceryOrder order;
  final String busySubstitution;
  final void Function(GrocerySubstitution substitution, bool accept) onDecision;
  final VoidCallback onCancel;

  const _OrderCard({
    required this.order,
    required this.busySubstitution,
    required this.onDecision,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final total = order.finalTotalSyp ?? order.estimatedTotalSyp;
    final saving = order.finalSavingsSyp ?? order.estimatedSavingsSyp;
    final pending = order.substitutions.where((s) => s.status == 'proposed').toList();
    return Container(
      padding: const EdgeInsets.all(JovxSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE4E8E4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.orderNumber, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                    if (order.requestedDeliveryBefore != null) Text('الوصول المطلوب قبل: ${_requestedDeadline(order.requestedDeliveryBefore!)} · توقيت سوريا'),
                    const SizedBox(height: 3),
                    Text('${order.items.length} أصناف', style: const TextStyle(color: JovxColors.gray)),
                  ],
                ),
              ),
              _StatusPill(status: order.status),
            ],
          ),
          const Divider(height: 24),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Expanded(child: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text('${_qty(item.actualQuantity ?? item.requestedQuantity)} ${_unit(item.unitCode)}'),
                  const SizedBox(width: 10),
                  Text(JovxCurrency.formatWithUnit(item.finalTotalSyp ?? item.estimatedTotalSyp)),
                ],
              ),
            ),
          ),
          if (pending.isNotEmpty) ...[
            const Divider(height: 24),
            const Text('مطلوب قرارك', style: TextStyle(fontWeight: FontWeight.w900, color: JovxColors.evergreen)),
            const SizedBox(height: 8),
            ...pending.map(
              (sub) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(JovxSpacing.sm),
                decoration: BoxDecoration(color: const Color(0xFFF8F4E8), borderRadius: BorderRadius.circular(JovxRadii.md)),
                child: Row(
                  children: [
                    Expanded(child: Text(sub.hasQuote
                        ? '${sub.productName}\n${_qty(sub.proposedQuantity)} ${_unit(sub.unitCode)} · سعر الوحدة ${JovxCurrency.formatWithUnit(sub.unitPriceSyp!)}\nالحد الأعلى مع فرق الوزن: ${JovxCurrency.formatWithUnit(sub.maximumTotalSyp!)}'
                        : 'تفاصيل هذا البديل غير مكتملة. اطلب من المتجر عرضًا جديدًا.')),
                    if (busySubstitution == sub.id)
                      const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    else ...[
                      IconButton(tooltip: 'رفض البديل', onPressed: () => onDecision(sub, false), icon: const Icon(Icons.close, color: Colors.red)),
                      IconButton(tooltip: 'قبول البديل بالسعر المعروض', onPressed: sub.hasQuote ? () => onDecision(sub, true) : null, icon: const Icon(Icons.check, color: JovxColors.emerald)),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            children: [
              Expanded(child: Text('الإجمالي: ${JovxCurrency.formatWithUnit(total)}', style: const TextStyle(fontWeight: FontWeight.w900))),
              if (saving > 0)
                Text('وفرت ${JovxCurrency.formatWithUnit(saving)}', style: const TextStyle(color: JovxColors.emerald, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(order.paymentStatus == 'confirmed' ? Icons.verified_outlined : Icons.payments_outlined, size: 18, color: order.paymentStatus == 'confirmed' ? JovxColors.emerald : JovxColors.gray),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  order.paymentStatus == 'confirmed'
                      ? 'الدفع عند التوصيل · تم التحصيل'
                      : order.status == 'cancelled'
                          ? 'الدفع عند التوصيل · لم يتم التحصيل'
                          : 'الدفع عند التوصيل · لم يُحصّل بعد',
                  style: TextStyle(color: order.paymentStatus == 'confirmed' ? JovxColors.emerald : JovxColors.gray, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (['placed', 'confirmed', 'awaiting_substitution'].contains(order.status)) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onCancel,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('إلغاء الطلب'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    return JovxStatusPill(
      label: _status(status),
      background: JovxColors.mintTint,
      foreground: JovxColors.evergreen,
      fontSize: 11,
      fontWeight: FontWeight.w900,
    );
  }
}

String _status(String value) {
  switch (value) {
    case 'placed':
      return 'تم الطلب';
    case 'confirmed':
      return 'مؤكد';
    case 'picking':
      return 'قيد التجهيز';
    case 'awaiting_substitution':
      return 'بانتظار بديل';
    case 'picked':
      return 'تم التجهيز';
    case 'packed':
      return 'تم التغليف';
    case 'ready':
      return 'جاهز';
    case 'out_for_delivery':
      return 'بالطريق';
    case 'delivered':
      return 'تم التوصيل';
    case 'cancelled':
      return 'ملغي';
    default:
      return value;
  }
}

String _unit(String value) {
  switch (value) {
    case 'kg':
      return 'كغ';
    case 'g':
      return 'غ';
    case 'bundle':
      return 'ربطة';
    case 'tray':
      return 'طبق';
    default:
      return '';
  }
}

String _qty(double value) {
  if ((value - value.round()).abs() < .0001) return value.round().toString();
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}


String _requestedDeadline(DateTime utc) {
  final d = utc.toUtc().add(const Duration(hours: 3));
  String two(int n) => '$n'.padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

