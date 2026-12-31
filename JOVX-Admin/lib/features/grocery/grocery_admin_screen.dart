import '../../widgets/admin_editor_scope.dart';
import 'grocery_receive_dialog.dart';
import 'grocery_categories_dialog.dart';
import 'grocery_remove_product_dialog.dart';
import 'grocery_whatsapp_card.dart';
import 'grocery_delete_receipt_dialog.dart';
import 'grocery_stock_adjustment_dialog.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../core/network/admin_api.dart';
import '../../core/media/admin_image_uploads.dart';
import '../../core/platform/admin_media_picker.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_numbers.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_catalog_browser.dart';
import '../../widgets/admin_weekly_records.dart';
import 'grocery_admin_rules.dart';
import 'grocery_setup_dialog.dart';

class GroceryAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  final int initialTabIndex;
  final bool managementOnly;

  const GroceryAdminScreen({
    super.key,
    required this.repository,
    this.initialTabIndex = 0,
    this.managementOnly = false,
  });

  @override
  State<GroceryAdminScreen> createState() => GroceryAdminScreenState();
}

class GroceryAdminScreenState extends State<GroceryAdminScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController tabs;
  late int _lastTabIndex;

  Map<String, dynamic> overview = const {};
  Map<String, dynamic> orders = const {};
  Map<String, dynamic> picking = const {};
  final Map<int, Map<String, dynamic>> _catalogProducts = {};
  Map<String, dynamic> get products => _catalogProducts[tabs.index] ?? const {};
  int _overviewRevision = 0;
  Map<String, dynamic> inventory = const {};
  final Set<int> _loadedTabs = <int>{};
  final Set<int> _loadingTabs = <int>{};
  Timer? opsTimer;
  bool _appForeground = true;
  Future<void>? _ordersInFlight;
  String _orderError = '';
  final Map<int, String> _sectionErrors = {};

  bool changingStore = false;
  int tabFor(int legacy) => widget.managementOnly && legacy == 0 ? 0 : legacy == 0
      ? 1
      : legacy == 1
      ? 0
      : 2;

  bool get loading =>
      _loadingTabs.contains(tabs.index) && !_loadedTabs.contains(tabs.index);

  @override
  void initState() {
    super.initState();
    tabs = TabController(
      length: 3,
      vsync: this,
      initialIndex: tabFor(widget.initialTabIndex),
    );
    _lastTabIndex = tabs.index;
    WidgetsBinding.instance.addObserver(this);
    tabs.addListener(_onTabChanged);
    unawaited(_loadTab(tabs.index));
    if (!widget.managementOnly) {
      opsTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => _refreshOrderOps(),
      );
    }
  }

  @override
  void didUpdateWidget(covariant GroceryAdminScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex == widget.initialTabIndex) return;
    final target = tabFor(widget.initialTabIndex);
    _lastTabIndex = target;
    if (tabs.index != target) tabs.animateTo(target);
    unawaited(_loadTab(target));
  }

  void _onTabChanged() {
    if (tabs.indexIsChanging || tabs.index == _lastTabIndex) return;
    _lastTabIndex = tabs.index;
    unawaited(_loadTab(tabs.index, force: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appForeground = state == AppLifecycleState.resumed;
    if (_appForeground) unawaited(_refreshOrderOps());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    opsTimer?.cancel();
    tabs.removeListener(_onTabChanged);
    tabs.dispose();
    super.dispose();
  }

  Future<void> _refreshOrderOps() async {
    if (widget.managementOnly ||
        !_appForeground ||
        tabs.index != 1 ||
        !_loadedTabs.contains(1) ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    await _loadTab(1, force: true);
  }

  Future<void> _loadOrderSnapshot() {
    final running = _ordersInFlight;
    if (running != null) return running;
    final future = _fetchOrderSnapshot().whenComplete(
      () => _ordersInFlight = null,
    );
    _ordersInFlight = future;
    return future;
  }

  Future<void> _fetchOrderSnapshot() async {
    final data = await widget.repository.groceryOrderOperations();
    if (!mounted) return;
    overview = {'store': data['store']};
    orders = {'rows': data['rows']};
    picking = {'rows': data['active_rows'], 'products': <dynamic>[]};
    _orderError = '';
  }

  Future<void> _loadTab(int index, {bool force = false}) async {
    if (_loadingTabs.contains(index)) return;
    if (!force && _loadedTabs.contains(index)) return;
    _loadingTabs.add(index);
    final overviewRevision = ++_overviewRevision;
    if (mounted) setState(() {});
    try {
      if (index == 1) {
        await _loadOrderSnapshot();
      } else {
        final result = await Future.wait([
          widget.repository.groceryProducts(),
          widget.repository.groceryOverview(),
          if (index == 2) widget.repository.groceryInventory(),
        ]);
        if (!mounted) return;
        _catalogProducts[index] = result[0];
        if (overviewRevision == _overviewRevision) overview = result[1];
        if (index == 2) inventory = result[2];
      }
      _sectionErrors.remove(index);
      _loadedTabs.add(index);
    } catch (e) {
      final message = e is AdminApiException
          ? adminErrorText(e)
          : 'تعذر تحميل البيانات. حاول مجددًا.';
      if (index == 1) {
        _orderError = message;
      } else {
        _sectionErrors[index] = message;
      }
    } finally {
      _loadingTabs.remove(index);
      if (mounted) setState(() {});
    }
  }

  Future<void> _setOpen(bool open) async {
    if (changingStore) return;
    setState(() => changingStore = true);
    try {
      await widget.repository.setGroceryStoreState({
        'active': true,
        'accepts_orders': open,
      });
      await load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    } finally {
      if (mounted) setState(() => changingStore = false);
    }
  }

  Future<void> _openManagement() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroceryManagementScreen(repository: widget.repository),
      ),
    );
    if (mounted) unawaited(_loadTab(tabs.index, force: true));
  }

  Future<void> load() async {
    // Fetch after any older background snapshot when a user changes an order.
    if (tabs.index == 1 && _ordersInFlight != null) {
      try {
        await _ordersInFlight;
      } catch (_) {
        /* Owner displays the error. */
      }
    }
    if (mounted) await _loadTab(tabs.index, force: true);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.managementOnly) return _managementWorkspace(context);
    return Column(
      children: [
        SwitchListTile.adaptive(
          title: Text(
            b(mapOf(overview['store'])['accepts_orders'])
                ? 'الدكان مفتوح'
                : 'الدكان مغلق',
          ),
          subtitle: const Text('استقبال طلبات جديدة'),
          value: b(mapOf(overview['store'])['accepts_orders']),
          onChanged:
              changingStore ||
                  overview.isEmpty ||
                  _sectionErrors.containsKey(tabs.index) ||
                  _loadingTabs.isNotEmpty
              ? null
              : _setOpen,
        ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: Row(
            children: [
              Expanded(
                child: TabBar(
                  controller: tabs,
                  tabs: const [
                    Tab(
                      child: Text(
                        'المنتجات والأصناف',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    Tab(
                      child: Text(
                        'طلبات الزبائن',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    Tab(
                      child: Text(
                        'المخزون',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'إعدادات الدكان',
                onPressed: _openManagement,
                icon: const Icon(Icons.settings_outlined),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: tabs,
                  children: [
                    _ProductsTab(
                      repository: widget.repository,
                      data: products,
                      onRefresh: load,
                    ),
                    _GroceryTodayTab(
                      repository: widget.repository,
                      overview: overview,
                      orders: orders,
                      picking: picking,
                      error: _orderError,
                      hasSnapshot: _loadedTabs.contains(1),
                      onRefresh: load,
                    ),
                    _GroceryInventoryHub(
                      repository: widget.repository,
                      inventory: inventory,
                      products: products,
                      onRefresh: load,
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _managementWorkspace(BuildContext context) {
    final error = _sectionErrors[tabs.index];
    final waiting = _loadingTabs.contains(tabs.index);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SwitchListTile.adaptive(
                title: Text(
                  overview.isEmpty
                      ? 'حالة الدكان غير متاحة'
                      : b(mapOf(overview['store'])['accepts_orders'])
                      ? 'الدكان مفتوح'
                      : 'الدكان مغلق',
                ),
                subtitle: const Text('استقبال طلبات جديدة'),
                value: b(mapOf(overview['store'])['accepts_orders']),
                onChanged:
                    changingStore ||
                        overview.isEmpty ||
                        error != null ||
                        waiting
                    ? null
                    : _setOpen,
              ),
            ),
            IconButton(
              tooltip: 'إعدادات الدكان',
              onPressed: _openManagement,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final entry in const {
                0: 'المنتجات والأصناف',
                2: 'المخزون',
              }.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: tabs.index == entry.key,
                    onSelected: (_) {
                      if (tabs.index == entry.key) return;
                      _lastTabIndex = entry.key;
                      tabs.index = entry.key;
                      unawaited(_loadTab(entry.key, force: true));
                    },
                  ),
                ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Text('تعذر تحديث بيانات الدكان. $error'),
                TextButton(
                  onPressed: waiting ? null : load,
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        if (waiting && _loadedTabs.contains(tabs.index))
          const LinearProgressIndicator(),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : !_loadedTabs.contains(tabs.index)
              ? const SizedBox.shrink()
              : AbsorbPointer(
                  absorbing: waiting || error != null,
                  child: tabs.index == 0
                      ? _ProductsTab(
                          repository: widget.repository,
                          data: products,
                          onRefresh: load,
                        )
                      : _GroceryInventoryHub(
                          repository: widget.repository,
                          inventory: inventory,
                          products: products,
                          onRefresh: load,
                        ),
                ),
        ),
      ],
    );
  }
}

/// Shared order actions used by the Home queue and the legacy grocery page.
class GroceryHomeOrderCard extends StatelessWidget {
  const GroceryHomeOrderCard({super.key, required this.repository,
    required this.order, required this.onRefresh});
  final AdminRepository repository;
  final Map<String, dynamic> order;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (const {'delivered', 'cancelled'}.contains(order['status'])) {
      return Card(child: ListTile(
        leading: Icon(_groceryStatusIcon(s(order['status']))),
        title: Text(s(order['order_number'])),
        subtitle: Text('${_groceryStatusArabic(s(order['status']))} · ${dateTimeText(order['created_at'])}'),
      ));
    }
    return _PickingOrderCard(repository: repository, order: order,
      products: const [], onRefresh: onRefresh);
  }
}

class _GroceryTodayTab extends StatelessWidget {
  final AdminRepository repository;
  final Map<String, dynamic> overview;
  final Map<String, dynamic> orders;
  final Map<String, dynamic> picking;
  final String error;
  final bool hasSnapshot;
  final Future<void> Function() onRefresh;

  const _GroceryTodayTab({
    required this.repository,
    required this.overview,
    required this.orders,
    required this.picking,
    required this.error,
    required this.hasSnapshot,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (error.isNotEmpty && !hasSnapshot) {
      return ListView(padding: const EdgeInsets.all(20), children: [
        EmptyState('تعذر تحميل الطلبات. $error'),
        FilledButton(onPressed: onRefresh, child: const Text('إعادة المحاولة')),
      ]);
    }
    final store = mapOf(overview['store']);
    final accepts = b(store['accepts_orders']);
    final pickingRows = mapList(picking['rows']);
    final products = mapList(picking['products']);
    final active = pickingRows
        .where((row) => !{'cancelled', 'delivered'}
            .contains(s(row['status'])))
        .toList();


    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 110),
        children: [
          if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12),
            child: Text('تعذر تحديث الطلبات؛ المعروض من آخر تحميل. $error', style: const TextStyle(color: AdminPalette.warning))),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: accepts
                  ? AdminPalette.greenSoft
                  : AdminPalette.goldSoft.withValues(alpha: .50),
              borderRadius: BorderRadius.circular(AdminRadius.large),
              border: Border.all(color: AdminPalette.line),
            ),
            child: Row(
              children: [
                Icon(
                  accepts ? Icons.storefront_rounded : Icons.pause_circle_outline_rounded,
                  color: accepts ? AdminPalette.success : AdminPalette.warning,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        accepts ? 'دكان الحارة يستقبل طلبات' : 'استقبال الطلبات متوقف',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        active.isEmpty
                            ? 'لا توجد طلبات تحتاج إجراء الآن'
                            : '${active.length} طلب يحتاج متابعة',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'تحديث',
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const AdminSectionHeader(
            title: 'الطلبات الحالية',
            subtitle: 'أكّد الطلب وأرسل الأرشفة، ثم أبلغ الزبون بالانطلاق، وأغلقه بعد التسليم.',
          ),
          const SizedBox(height: 8),
          if (active.isEmpty)
            const EmptyState('لا توجد طلبات بانتظار التجهيز')
          else
            AdminWeeklyRecords(grouped: false, rows: active, storageKey: 'grocery-active', needsAction: (_) => true,
              recordBuilder: (order) => _PickingOrderCard(
                repository: repository,
                order: order,
                products: products,
                onRefresh: onRefresh,
              ),
            ),

        ],
      ),
    );
  }
}

class _GroceryInventoryHub extends StatelessWidget {
  final AdminRepository repository;
  final Map<String, dynamic> inventory;
  final Map<String, dynamic> products;
  final Future<void> Function() onRefresh;

  const _GroceryInventoryHub({
    required this.repository,
    required this.inventory,
    required this.products,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return _InventoryTab(
      repository: repository,
      data: inventory,
      productData: products,
      onRefresh: onRefresh,
    );
  }
}

class GroceryManagementScreen extends StatefulWidget {
  final AdminRepository repository;
  const GroceryManagementScreen({super.key, required this.repository});
  @override
  State<GroceryManagementScreen> createState() => _GroceryManagementScreenState();
}
class _GroceryManagementScreenState extends State<GroceryManagementScreen> {
  Map<String, dynamic> overview = const {};
  bool loading = true;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try { final data = await widget.repository.groceryOverview();
      if (mounted) setState(() => overview = data);
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    } finally { if (mounted) setState(() => loading = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('إعدادات الدكان')),
    body: loading ? const Center(child: CircularProgressIndicator())
      : _OverviewTab(repository: widget.repository, data: overview, onRefresh: load),
  );
}

class _OverviewTab extends StatelessWidget {
  final AdminRepository repository;
  final Map<String, dynamic> data;
  final Future<void> Function() onRefresh;

  const _OverviewTab({
    required this.repository,
    required this.data,
    required this.onRefresh,
  });

  Map<String, dynamic> pickupOf(Map<String, dynamic> store) =>
      mapOf(mapOf(store['metadata'])['pickup_address']);

  Future<void> editPickup(
    BuildContext context,
    Map<String, dynamic> store,
  ) async {
    final pickup = pickupOf(store);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => GrocerySetupDialog(
        pickup: true,
        initial: {
          ...pickup,
          'name': s(pickup['name'], s(store['name_ar'], 'دكان الحارة')),
          'city': s(pickup['city'], s(store['city'])),
          'area': s(pickup['area'], s(store['area'])),
        },
        onSave: (values) async {
          await repository.setGroceryPickupAddress(values);
        },
      ),
    );
    if (saved != true || !context.mounted) return;
    showAdminSnack(context, 'تم حفظ نقطة الاستلام.');
    await onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final store = mapOf(data['store']);
    final pickup = pickupOf(store);
    return ListView(padding: const EdgeInsets.all(16), children: [
      ListTile(leading: const Icon(Icons.chat_outlined), title: const Text('واتساب الأرشفة'),
        subtitle: Text(s(mapOf(store['metadata'])['delivery_whatsapp_phone'], 'غير محدد')),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () => editGroceryWhatsAppPhone(context, repository,
          s(mapOf(store['metadata'])['delivery_whatsapp_phone']), onRefresh)),
      ListTile(leading: const Icon(Icons.location_on_outlined), title: const Text('عنوان الدكان'),
        subtitle: Text('${s(pickup['city'])} · ${s(pickup['area'])} · ${s(pickup['street'])}'),
        trailing: const Icon(Icons.edit_outlined), onTap: () => editPickup(context, store)),
    ]);
  }
}

class _PickingOrderCard extends StatelessWidget {
  final AdminRepository repository;
  final Map<String, dynamic> order;
  final List<Map<String, dynamic>> products;
  final Future<void> Function() onRefresh;

  const _PickingOrderCard({required this.repository, required this.order, required this.products, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final status = s(order['status']);
    final items = mapList(order['items']);
    if ({'placed', 'confirmed', 'picking', 'ready', 'out_for_delivery'}.contains(status) && items.every((i) => {'reserved', 'picking'}.contains(s(i['status'])))) {
      return GroceryWhatsAppCard(key: ValueKey(s(order['id'])), repository: repository, order: order, onRefresh: onRefresh);
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: Icon(_groceryStatusIcon(status), color: _groceryStatusColor(status)),
        title: Text('${s(order['order_number'])} · ${_groceryStatusArabic(status)}', style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text('${s(order['member_name'], 'عضو')} · ${items.length} صنف'),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          if (status == 'placed' || status == 'confirmed')
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _run(context, () => repository.startGroceryPicking(s(order['id']))),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('ابدأ التجهيز'),
              ),
            ),
          if (status == 'picking' || status == 'awaiting_substitution')
            ...items.map((item) => _PickingItemTile(
                  repository: repository,
                  item: item,
                  products: products,
                  onRefresh: onRefresh,
                )),
          if (status == 'picked')
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  final ok = await _showPackDialog(context, repository, order);
                  if (ok && context.mounted) await onRefresh();
                },
                icon: const Icon(Icons.inventory_2_outlined),
                label: const Text('فحص الجودة والتغليف'),
              ),
            ),
          if (status == 'packed')
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _run(context, () => repository.markGroceryOrderReady(s(order['id']))),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('جاهز للتسليم'),
              ),
            ),
          if ({'placed', 'confirmed', 'awaiting_substitution'}.contains(status)) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () async {
                  final ok = await _showCancelGroceryOrderDialog(context, repository, order);
                  if (ok && context.mounted) await onRefresh();
                },
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('إلغاء الطلب'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
      if (context.mounted) await onRefresh();
    } on AdminApiException catch (e) {
      if (e.code == 'NETWORK_TIMEOUT' || e.code == 'NETWORK_ERROR') {
        if (context.mounted) await onRefresh();
        if (context.mounted) {
          showAdminSnack(
            context,
            'انقطع الاتصال بعد الإجراء. حدثنا الحالة من السيرفر؛ تحقق منها قبل إعادة الضغط.',
          );
        }
      } else if (context.mounted) {
        showAdminSnack(context, _groceryError(e), error: true);
      }
    }
  }
}

class _PickingItemTile extends StatelessWidget {
  final AdminRepository repository;
  final Map<String, dynamic> item;
  final List<Map<String, dynamic>> products;
  final Future<void> Function() onRefresh;

  const _PickingItemTile({required this.repository, required this.item, required this.products, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final status = s(item['status']);
    final unit = _unitArabic(s(item['unit_code']));
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: .55)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: Text(s(item['product_name_snapshot']), style: const TextStyle(fontWeight: FontWeight.w900))),
            Text('${_qty(item['requested_quantity'])} $unit', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 4),
          Text('الحالة: ${_groceryItemStatusArabic(status)}${item['actual_quantity'] == null ? '' : ' · فعلي ${_qty(item['actual_quantity'])} $unit'}'),
          if (status == 'picking' || status == 'reserved') ...[
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    final ok = await _showPickItemDialog(context, repository, item);
                    if (ok && context.mounted) await onRefresh();
                  },
                  icon: const Icon(Icons.scale_outlined),
                  label: Text(s(item['sale_type']) == 'weight' ? 'أدخل الوزن' : 'اعتماد'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await repository.markGroceryItemUnavailable(s(item['id']), reason: 'غير متوفر أثناء التجهيز');
                      if (context.mounted) await onRefresh();
                    } on AdminApiException catch (e) {
                      if (e.code == 'NETWORK_TIMEOUT' || e.code == 'NETWORK_ERROR') {
                        if (context.mounted) await onRefresh();
                        if (context.mounted) showAdminSnack(context, 'انقطع الاتصال؛ حدثنا حالة الصنف من السيرفر قبل إعادة الإجراء.');
                      } else if (context.mounted) {
                        showAdminSnack(context, _groceryError(e), error: true);
                      }
                    }
                  },
                  icon: const Icon(Icons.remove_shopping_cart_outlined),
                  label: const Text('غير متوفر'),
                ),
              ),
            ]),
          ],
          if (status == 'substitution_needed') ...[
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () async {
                final ok = await _showSubstitutionDialog(context, repository, item, products);
                if (ok && context.mounted) await onRefresh();
              },
              icon: const Icon(Icons.swap_horiz_rounded),
              label: const Text('اختيار بديل'),
            ),
          ],
          if (status == 'substitution_proposed')
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('تم اقتراح بديل وينتظر قرار العميل.', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

Future<bool> _showCancelGroceryOrderDialog(BuildContext context, AdminRepository repository, Map<String, dynamic> order) async {
  final reason = TextEditingController();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AdminEditorScope(controllers: [reason], child: AlertDialog(
      title: const Text('إلغاء الطلب؟'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('سيتم إلغاء ${s(order['order_number'])} وفك أي حجز متبقٍ للمنتجات.'),
          const SizedBox(height: 10),
          TextField(
            controller: reason,
            maxLength: 240,
            decoration: const InputDecoration(labelText: 'سبب الإلغاء (اختياري)'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('تأكيد الإلغاء')),
      ],
    )),
  );
  if (confirmed != true || !context.mounted) return false;
  try {
    await repository.cancelGroceryOrder(s(order['id']), reason: reason.text.trim());
    if (context.mounted) showAdminSnack(context, 'تم إلغاء الطلب وفك الحجز.');
    return true;
  } on AdminApiException catch (e) {
    if (e.code == 'NETWORK_TIMEOUT' || e.code == 'NETWORK_ERROR') {
      if (context.mounted) showAdminSnack(context, 'انقطع الاتصال؛ سنعيد تحميل الطلب للتحقق من نتيجة الإلغاء.');
      return true;
    }
    if (context.mounted) showAdminSnack(context, _groceryError(e), error: true);
    return false;
  }
}

Future<bool> _showPickItemDialog(BuildContext context, AdminRepository repository, Map<String, dynamic> item) async {
  final weighted = s(item['sale_type']) == 'weight';
  final requested = double.tryParse(s(item['requested_quantity'])) ?? 0;
  final controller = TextEditingController(text: weighted ? requested.toStringAsFixed(3) : _qty(item['requested_quantity']));
  final note = TextEditingController();
  var submitting = false;
  String? inputError;
  final result = await showDialog<bool>(
    context: context, barrierDismissible: false,
    builder: (ctx) => AdminEditorScope(controllers: [controller, note],
      child: StatefulBuilder(builder: (ctx, setLocal) => PopScope(
        canPop: !submitting,
        child: AlertDialog(
          title: Text(weighted ? 'الوزن الفعلي' : 'اعتماد الكمية'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: controller, enabled: !submitting,
              keyboardType: TextInputType.numberWithOptions(decimal: weighted),
              decoration: InputDecoration(labelText: weighted ? 'الوزن الفعلي (${_unitArabic(s(item['unit_code']))})' : 'الكمية', errorText: inputError)),
            const SizedBox(height: 8),
            TextField(controller: note, enabled: !submitting, decoration: const InputDecoration(labelText: 'ملاحظة اختيارية')),
          ])),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: submitting ? null : () async {
              if (submitting) return;
              final q = parseGroceryPickedQuantity(controller.text, weighted: weighted);
              if (q == null) {
                setLocal(() => inputError = weighted ? 'أدخل وزنًا موجبًا صالحًا.' : 'أدخل عدد وحدات صحيحًا أكبر من صفر.');
                return;
              }
              setLocal(() { submitting = true; inputError = null; });
              try {
                await repository.pickGroceryItem(s(item['id']), q, note: note.text.trim());
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (!ctx.mounted) return;
                if (e is AdminApiException && e.code != 'NETWORK_TIMEOUT' && e.code != 'NETWORK_ERROR') {
                  setLocal(() { submitting = false; inputError = _groceryError(e); });
                } else {
                  showAdminSnack(ctx, 'تعذر تأكيد النتيجة؛ ستُحدّث حالة الطلب قبل إعادة المحاولة.', error: true);
                  Navigator.pop(ctx, true);
                }
              }
            }, child: Text(submitting ? 'جارٍ الاعتماد…' : 'اعتماد')),
          ],
        ),
      )),
    ),
  );
  return result == true;
}

Future<bool> _showSubstitutionDialog(BuildContext context, AdminRepository repository, Map<String, dynamic> item, List<Map<String, dynamic>> products) async {
  // Legacy substitutions load their catalog only when explicitly requested.
  if (products.isEmpty) {
    try {
      final data = await repository.groceryReplacementProducts();
      if (!context.mounted) return false;
      products = mapList(data['products']);
    } on AdminApiException catch (error) {
      if (context.mounted) showAdminSnack(context, adminErrorText(error), error: true);
      return false;
    }
  }
  final currentId = s(item['fulfillment_product_id']);
  final available = products.where((p) => s(p['id']) != currentId && double.tryParse(s(mapOf(p['stock'])['available_quantity'], '0'))! > 0).toList();
  if (available.isEmpty) {
    showAdminSnack(context, 'لا يوجد بديل متوفر بالمخزون.', error: true);
    return false;
  }
  var productId = s(available.first['id']);
  final qty = TextEditingController(text: s(item['requested_quantity'], '1'));
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(builder: (context, setLocal) => AlertDialog(
      title: const Text('اختيار بديل'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(
          initialValue: productId,
          decoration: const InputDecoration(labelText: 'المنتج البديل'),
          items: available.map((p) => DropdownMenuItem(value: s(p['id']), child: Text('${s(p['name_ar'])} · متاح ${_qty(mapOf(p['stock'])['available_quantity'])}'))).toList(),
          onChanged: (value) => setLocal(() => productId = value ?? productId),
        ),
        const SizedBox(height: 8),
        TextField(controller: qty, inputFormatters: const [AdminDecimalInputFormatter()], keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'الكمية المقترحة')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () async {
          final q = parseAdminDecimal(qty.text);
          if (q == null || q <= 0) return;
          try {
            await repository.proposeGrocerySubstitution(s(item['id']), productId, q, reason: 'بديل أثناء التجهيز');
            if (context.mounted) Navigator.pop(context, true);
          } on AdminApiException catch (e) {
            if (e.code == 'NETWORK_TIMEOUT' || e.code == 'NETWORK_ERROR') {
              if (context.mounted) {
                showAdminSnack(context, 'انقطع الاتصال؛ سنغلق النافذة ونحدث الحالة من السيرفر قبل أي إعادة محاولة.');
                Navigator.pop(context, true);
              }
            } else if (context.mounted) {
              showAdminSnack(context, _groceryError(e), error: true);
            }
          }
        }, child: const Text('اعتماد البديل')),
      ],
    )),
  );
  return result == true;
}

Future<bool> _showPackDialog(BuildContext context, AdminRepository repository, Map<String, dynamic> order) async {
  final bags = TextEditingController(text: '1');
  final note = TextEditingController();
  var quality = true;
  var cold = true;
  var meat = true;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(builder: (context, setLocal) => AlertDialog(
      title: Text('تغليف ${s(order['order_number'])}'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: bags, inputFormatters: const [AdminDigitsInputFormatter()], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الأكياس')),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: quality, onChanged: (v) => setLocal(() => quality = v ?? false), title: const Text('فحص الجودة مكتمل')),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: cold, onChanged: (v) => setLocal(() => cold = v ?? false), title: const Text('المبردات محفوظة بشكل صحيح')),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: meat, onChanged: (v) => setLocal(() => meat = v ?? false), title: const Text('اللحوم/الفروج مفصولة')),
        TextField(controller: note, decoration: const InputDecoration(labelText: 'ملاحظة')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: quality ? () async {
          try {
            await repository.packGroceryOrder(s(order['id']), bagsCount: int.tryParse(bags.text) ?? 1, qualityChecked: quality, coldChainChecked: cold, meatSeparated: meat, note: note.text.trim());
            if (context.mounted) Navigator.pop(context, true);
          } on AdminApiException catch (e) {
            if (e.code == 'NETWORK_TIMEOUT' || e.code == 'NETWORK_ERROR') {
              if (context.mounted) {
                showAdminSnack(context, 'انقطع الاتصال؛ سنغلق النافذة ونحدث الحالة من السيرفر قبل أي إعادة محاولة.');
                Navigator.pop(context, true);
              }
            } else if (context.mounted) {
              showAdminSnack(context, _groceryError(e), error: true);
            }
          }
        } : null, child: const Text('إتمام التغليف')),
      ],
    )),
  );
  return result == true;
}

String _groceryStatusArabic(String status) => switch (status) {
  'placed' => 'جديد',
  'confirmed' => 'تم التأكيد',
  'picking' => 'قيد التجهيز',
  'awaiting_substitution' => 'بانتظار بديل',
  'picked' => 'تم الجمع',
  'packed' => 'مغلف',
  'ready' => 'جاهز',
  'out_for_delivery' => 'بالتوصيل',
  'delivered' => 'تم التسليم',
  'cancelled' => 'ملغي',
  _ => status,
};

String _groceryItemStatusArabic(String status) => switch (status) {
  'reserved' => 'محجوز',
  'picking' => 'قيد الجمع',
  'substitution_needed' => 'يحتاج بديل',
  'substitution_proposed' => 'بديل مقترح',
  'picked' => 'تم',
  'removed' => 'محذوف من الطلب',
  _ => status,
};

IconData _groceryStatusIcon(String status) => switch (status) {
  'placed' || 'confirmed' => Icons.receipt_long_outlined,
  'picking' => Icons.shopping_basket_outlined,
  'awaiting_substitution' => Icons.swap_horiz_rounded,
  'picked' => Icons.fact_check_outlined,
  'packed' => Icons.inventory_2_outlined,
  'ready' => Icons.check_circle_outline_rounded,
  'cancelled' => Icons.cancel_outlined,
  _ => Icons.local_grocery_store_outlined,
};

Color _groceryStatusColor(String status) => switch (status) {
  'cancelled' => AdminPalette.danger,
  'awaiting_substitution' => AdminPalette.warning,
  'ready' || 'picked' || 'packed' => AdminPalette.emerald,
  _ => AdminPalette.ink,
};

String _groceryError(AdminApiException e) {
  final detail = s(e.data['detail']);
  if (detail.contains('actual_weight_outside_tolerance')) return 'الوزن الفعلي خارج هامش السماح المحدد للمنتج.';
  if (detail.contains('insufficient_available_stock')) return 'المخزون المتاح لا يكفي لهذه العملية.';
  if (detail.contains('order_not_ready_for_picking')) return 'الطلب ليس بحالة تسمح ببدء التجهيز.';
  if (detail.contains('order_not_ready_for_packing')) return 'لا يمكن التغليف قبل إنهاء جميع الأصناف.';
  return detail.isNotEmpty ? detail : adminErrorText(e);
}

class _ProductsTab extends StatelessWidget {
  final AdminRepository repository;
  final Map<String, dynamic> data;
  final Future<void> Function() onRefresh;

  const _ProductsTab({
    required this.repository,
    required this.data,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final rows = mapList(data['rows']);
    final categories = mapList(data['categories']);

    return AdminCatalogBrowser(
      rows: rows,
      onRefresh: onRefresh,
      emptyMessage: 'لا توجد منتجات بعد',
      searchText: (row) =>
          '${s(row['name_ar'])} ${s(row['sku'])} ${s(row['category_name_ar'])}',
      categoryOf: (row) => s(row['category_name_ar']),
      categoryNames: categories.map((c) => s(c['name_ar'])).toList(),
      statusLabels: const {
        'active': 'فعّالة',
        'draft': 'مسودة',
        'paused': 'متوقفة',
        'archived': 'مؤرشفة',
      },
      actions: [
        TextButton.icon(
          onPressed: () async {
            final saved = await showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (_) => GrocerySetupDialog(
                pickup: false,
                existingCategoryNames: categories.map((c) => s(c['name_ar'])).toList(),
                onSave: (values) async {
                  await repository.groceryAction('create_category', values);
                },
              ),
            );
            if (saved == true && context.mounted) {
              showAdminSnack(context, 'تم حفظ التصنيف. يمكنك اختياره عند إضافة منتج.');
              await onRefresh();
            }
          },
          icon: const Icon(Icons.category_outlined),
          label: const Text('إضافة تصنيف'),
        ),
        TextButton.icon(
          onPressed: () async {
            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => GroceryCategoriesDialog(repository: repository, categories: categories),
            );
            if (context.mounted) await onRefresh();
          },
          icon: const Icon(Icons.edit_note),
          label: const Text('إدارة التصنيفات'),
        ),
        if (categories.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('أضف تصنيفًا أولًا، ثم أضف منتجات الدكان ضمنه.'),
          ),
        FilledButton.icon(
          onPressed: categories.isEmpty
              ? null
              : () async {
                  final saved = await _showProductDialog(
                    context,
                    repository,
                    categories,
                  );
                  if (saved && context.mounted) await onRefresh();
                },
          icon: const Icon(Icons.add_box_outlined),
          label: const Text('إضافة منتج'),
        ),
      ],
      itemBuilder: (row) {
        final listPrice = row['list_price_syp'];
        final memberPrice = row['member_price_syp'];
        return Card(
          margin: const EdgeInsets.only(bottom: 9),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              final saved = await _showProductDialog(
                context,
                repository,
                categories,
                product: row,
              );
              if (saved && context.mounted) await onRefresh();
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _GroceryProductThumb(
                    imageUrl: s(row['image_url']),
                    saleType: s(row['sale_type']),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s(row['name_ar']),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${s(row['category_name_ar'])} · ${s(row['sku'])}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AdminStatusChip(s(row['status'], 'draft')),
                            Text(
                              listPrice == null
                                  ? 'بدون سعر'
                                  : 'عام ${money(listPrice)}',
                            ),
                            if (memberPrice != null)
                              Text('عضو ${money(memberPrice)}'),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                              ),
                              onPressed: () async {
                                final saved = await _showPriceDialog(
                                  context,
                                  repository,
                                  row,
                                );
                                if (saved && context.mounted) await onRefresh();
                              },
                              icon: const Icon(Icons.sell_outlined, size: 17),
                              label: const Text('السعر'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GroceryProductThumb extends StatelessWidget {
  final String imageUrl;
  final String saleType;

  const _GroceryProductThumb({
    required this.imageUrl,
    required this.saleType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 66,
      height: 66,
      decoration: BoxDecoration(
        color: AdminPalette.greenSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminPalette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl.isEmpty
          ? Icon(
              saleType == 'weight' ? Icons.scale_outlined : Icons.inventory_2_outlined,
              color: AdminPalette.emerald,
            )
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              cacheWidth: (66 * MediaQuery.devicePixelRatioOf(context)).ceil(),
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                color: AdminPalette.warning,
              ),
            ),
    );
  }
}

/// Picks, crops to a square, previews and confirms a grocery product picture;
/// answers the confirmed file.
Future<String?> _pickAndCropGroceryProductImage(BuildContext context) async {
  final picked = <String>[];
  ConfirmedImage? image;
  try {
    image = await pickImageWithPreview(
      context,
      pick: () async {
        final path = await AdminMediaPicker.pickProductImage();
        if (path != null && path.trim().isNotEmpty) picked.add(path);
        return path;
      },
      spec: AdminImageUploads.groceryProduct,
      confirmLabel: ImageUploadStrings.use,
    );
  } on PlatformException catch (error) {
    if (context.mounted) {
      showAdminSnack(
        context,
        error.code == 'PICKER_BUSY'
            ? 'منتقي الصور مفتوح بالفعل.'
            : 'تعذر فتح الصورة المختارة.',
        error: true,
      );
    }
  }
  for (final path in picked) {
    try {
      final sourceFile = File(path);
      if (path != image?.value && await sourceFile.exists()) {
        await sourceFile.delete();
      }
    } catch (_) {
      // Cache cleanup is best effort and must never break image selection.
    }
  }
  return image?.value;
}

class _InventoryTab extends StatefulWidget {
  final AdminRepository repository;
  final Map<String, dynamic> data;
  final Map<String, dynamic> productData;
  final Future<void> Function() onRefresh;

  const _InventoryTab({required this.repository, required this.data,
    required this.productData, required this.onRefresh});

  @override
  State<_InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<_InventoryTab> {
  String query = '';

  bool _expired(Map<String, dynamic> lot) {
    final expiry = DateTime.tryParse(s(lot['expiry_date']));
    if (expiry == null) return false;
    final now = DateTime.now().toUtc();
    return DateTime.utc(expiry.year, expiry.month, expiry.day)
        .isBefore(DateTime.utc(now.year, now.month, now.day));
  }

  Future<void> _receive(List<Map<String, dynamic>> products) async {
    final saved = await _showReceiveDialog(context, widget.repository, products);
    if (saved && mounted) await widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final products = mapList(widget.productData['rows']);

    final stock = {for (final row in mapList(widget.data['rows'])) s(row['product_id']): row};
    final lots = mapList(widget.data['lots']);
    final visible = products.where((p) =>
      '${s(p['name_ar'])} ${s(p['sku'])}'.toLowerCase().contains(query.toLowerCase())).toList();
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          const SizedBox(height: 12),
          const Text('المخزون الحالي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          FilledButton.icon(
            onPressed: products.isEmpty ? null : () => _receive(products),
            icon: const Icon(Icons.add_shopping_cart_outlined),
            label: const Text('إضافة بضاعة'),
          ),
          const SizedBox(height: 8),
          TextField(
            onChanged: (value) => setState(() => query = value.trim()),
            decoration: const InputDecoration(
              hintText: 'ابحث عن منتج…', prefixIcon: Icon(Icons.search)),
          ),
          const SizedBox(height: 12),
          if (products.isEmpty) const EmptyState('أضف منتجًا ثم استلم كميته هنا.')
          else if (visible.isEmpty) const EmptyState('لا توجد نتائج لهذا البحث.')
          else ...visible.map((product) {
            final id = s(product['id']);
            final row = stock[id];
            final productLots = lots.where((lot) => s(lot['product_id']) == id).toList();
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                key: PageStorageKey('grocery-stock-$id'),
                leading: SizedBox(width: 40, height: 40, child: _GroceryProductThumb(
                  imageUrl: s(product['image_url']), saleType: s(product['sale_type']))),
                title: Text(s(product['name_ar']), style: const TextStyle(fontWeight: FontWeight.w900)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('الموجود ${_qty(row?['on_hand_quantity'] ?? 0)} ${_unitArabic(s(product['unit_code']))} · المحجوز ${_qty(row?['reserved_quantity'] ?? 0)}'),
                    if (productLots.any(_expired))
                      const Text('توجد دفعة منتهية الصلاحية', style: TextStyle(color: AdminPalette.danger)),
                    if (row != null && b(row['needs_reorder']))
                      const Text('الكمية منخفضة', style: TextStyle(color: AdminPalette.warning)),
                  ]),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: [
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    FilledButton.icon(onPressed: () => _receive([product]),
                      icon: const Icon(Icons.add), label: const Text('إضافة كمية')),
                    OutlinedButton.icon(onPressed: productLots.isEmpty ? null : () async {
                      final saved = await showDialog<bool>(context: context, barrierDismissible: false,
                        builder: (_) => GroceryStockAdjustmentDialog(
                          repository: widget.repository, productName: s(product['name_ar']), lots: productLots));
                      if (saved == true && mounted) await widget.onRefresh();
                    }, icon: const Icon(Icons.edit_note), label: const Text('تعديل الكمية')),
                  ]),
                  if (productLots.isEmpty) const Padding(
                    padding: EdgeInsets.all(12), child: Text('لا توجد دفعات معروضة لهذا المنتج.'))
                  else ...productLots.map((lot) {
                    final expired = _expired(lot);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('الكمية ${_qty(lot['on_hand_quantity'])} · المحجوز ${_qty(lot['reserved_quantity'])}'),
                      subtitle: Text('${expired ? 'منتهية الصلاحية' : 'الصلاحية'}: ${s(lot['expiry_date'], 'غير محددة')}\nدفعة ${s(lot['batch_code'], '—')}',
                        style: expired ? const TextStyle(color: AdminPalette.danger) : null),
                      isThreeLine: true,
                      trailing: IconButton(
                        tooltip: 'حذف استلام مسجل بالخطأ',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final deleted = await showDialog<bool>(context: context, barrierDismissible: false,
                            builder: (_) => GroceryDeleteReceiptDialog(
                              productName: s(product['name_ar']),
                              onDelete: () async {
                                await widget.repository.groceryAction('delete_receipt', {'lot_id': s(lot['id'])});
                              }));
                          if (deleted == true && mounted) await widget.onRefresh();
                        },
                      ),
                    );
                  }),
                ],
              ),
            );
          }),

        ],
      ),
    );
  }
}

Future<bool> _showProductDialog(
  BuildContext context,
  AdminRepository repository,
  List<Map<String, dynamic>> categories, {
  Map<String, dynamic>? product,
}) async {
  if (categories.isEmpty) {
    showAdminSnack(context, 'لا توجد تصنيفات لدكان الحارة.', error: true);
    return false;
  }
  var productRemoved = false;
  final name = TextEditingController(text: s(product?['name_ar']));
  final sku = TextEditingController(text: s(product?['sku']));
  final description = TextEditingController(text: s(product?['description_ar']));
  final step = TextEditingController(text: s(product?['quantity_step'], '1'));
  final tolerance = TextEditingController(text: s(product?['weight_tolerance_percent'], '10'));
  final reorder = TextEditingController(text: s(product?['reorder_level'], '0'));
  var categoryId = s(product?['category_id'], s(categories.first['id']));
  var saleType = s(product?['sale_type'], 'piece');
  var unit = s(product?['unit_code'], saleType == 'weight' ? 'kg' : 'piece');
  var status = s(product?['status'], 'draft');
  var expiry = b(product?['track_expiry']);
  var perishable = b(product?['perishable']);
  var substitution = product == null ? true : b(product['allow_substitution'], true);
  final currentImageUrl = s(product?['image_url']);
  String? pendingImagePath;
  var removeImage = false;

  final result = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setLocal) => AlertDialog(
        title: Text(product == null ? 'إضافة منتج' : 'تعديل المنتج'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AdminPalette.line),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: 170,
                          height: 170,
                          child: pendingImagePath != null
                              ? Image.file(
                                  File(pendingImagePath!),
                                  fit: BoxFit.cover,
                                  filterQuality: FilterQuality.high,
                                )
                              : (!removeImage && currentImageUrl.isNotEmpty)
                                  ? Image.network(
                                      currentImageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        color: AdminPalette.greenSoft,
                                        child: const Icon(Icons.broken_image_outlined, size: 42),
                                      ),
                                    )
                                  : Container(
                                      color: AdminPalette.greenSoft,
                                      child: const Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.add_photo_alternate_outlined, size: 42, color: AdminPalette.emerald),
                                          SizedBox(height: 6),
                                          Text('بدون صورة'),
                                        ],
                                      ),
                                    ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () async {
                              final cropped = await _pickAndCropGroceryProductImage(context);
                              if (cropped != null && context.mounted) {
                                final previous = pendingImagePath;
                                if (previous != null && previous != cropped) {
                                  unawaited(File(previous).delete().then<void>((_) {}).catchError((_) {}));
                                }
                                setLocal(() {
                                  pendingImagePath = cropped;
                                  removeImage = false;
                                });
                              }
                            },
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(
                              pendingImagePath != null || (!removeImage && currentImageUrl.isNotEmpty)
                                  ? 'تغيير الصورة'
                                  : 'إضافة صورة',
                            ),
                          ),
                          if (pendingImagePath != null || (!removeImage && currentImageUrl.isNotEmpty))
                            OutlinedButton.icon(
                              onPressed: () {
                                final previous = pendingImagePath;
                                if (previous != null) {
                                  unawaited(File(previous).delete().then<void>((_) {}).catchError((_) {}));
                                }
                                setLocal(() {
                                  pendingImagePath = null;
                                  removeImage = true;
                                });
                              },
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: const Text('حذف الصورة'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'الصورة تُقص 1:1 ويمكنك تحريكها وتكبيرها قبل الاعتماد.',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المنتج')),
                const SizedBox(height: 8),
                TextField(controller: sku, decoration: const InputDecoration(labelText: 'SKU')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  itemHeight: null,
                  initialValue: categories.any((x) => s(x['id']) == categoryId) ? categoryId : s(categories.first['id']),
                  decoration: const InputDecoration(labelText: 'التصنيف'),
                  items: categories.map((c) => DropdownMenuItem(value: s(c['id']), child: Text(s(c['name_ar'])))).toList(),
                  onChanged: (value) => setLocal(() => categoryId = value ?? categoryId),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  itemHeight: null,
                  initialValue: saleType,
                  decoration: const InputDecoration(labelText: 'طريقة البيع'),
                  items: const [
                    DropdownMenuItem(value: 'piece', child: Text('بالقطعة')),
                    DropdownMenuItem(value: 'weight', child: Text('بالوزن')),
                    DropdownMenuItem(value: 'pack', child: Text('بالباكيت/الربطة')),
                  ],
                  onChanged: (value) => setLocal(() {
                    saleType = value ?? saleType;
                    if (saleType == 'weight' && !const ['kg', 'g'].contains(unit)) {
                      unit = 'kg';
                    } else if (saleType != 'weight' && const ['kg', 'g'].contains(unit)) {
                      unit = saleType == 'pack' ? 'pack' : 'piece';
                    }
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  itemHeight: null,
                  initialValue: saleType == 'weight'
                      ? (const ['kg', 'g'].contains(unit) ? unit : 'kg')
                      : (const ['piece', 'pack', 'bottle', 'box', 'liter', 'ml', 'tray', 'bundle'].contains(unit)
                          ? unit
                          : (saleType == 'pack' ? 'pack' : 'piece')),
                  decoration: const InputDecoration(labelText: 'الوحدة'),
                  items: saleType == 'weight'
                      ? const [
                          DropdownMenuItem(value: 'kg', child: Text('كغ')),
                          DropdownMenuItem(value: 'g', child: Text('غرام')),
                        ]
                      : const [
                          DropdownMenuItem(value: 'piece', child: Text('حبة')),
                          DropdownMenuItem(value: 'pack', child: Text('باكيت')),
                          DropdownMenuItem(value: 'bottle', child: Text('عبوة')),
                          DropdownMenuItem(value: 'box', child: Text('علبة/صندوق')),
                          DropdownMenuItem(value: 'liter', child: Text('ليتر')),
                          DropdownMenuItem(value: 'ml', child: Text('مل')),
                          DropdownMenuItem(value: 'tray', child: Text('طبق')),
                          DropdownMenuItem(value: 'bundle', child: Text('ربطة')),
                        ],
                  onChanged: (value) => setLocal(() => unit = value ?? unit),
                ),
                const SizedBox(height: 8),
                TextField(controller: step, inputFormatters: const [AdminDecimalInputFormatter()], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'خطوة الكمية')),
                const SizedBox(height: 8),
                TextField(controller: reorder, inputFormatters: const [AdminDecimalInputFormatter()], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'حد إعادة الطلب')),
                if (saleType == 'weight') ...[
                  const SizedBox(height: 8),
                  TextField(controller: tolerance, inputFormatters: const [AdminDecimalInputFormatter()], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'سماحية الوزن %')),
                ],
                const SizedBox(height: 8),
                TextField(controller: description, minLines: 2, maxLines: 3, decoration: const InputDecoration(labelText: 'وصف مختصر')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  itemHeight: null,
                  initialValue: const ['draft', 'active', 'paused', 'archived'].contains(status) ? status : 'draft',
                  decoration: const InputDecoration(labelText: 'الحالة'),
                  items: const [
                    DropdownMenuItem(value: 'draft', child: Text('مسودة')),
                    DropdownMenuItem(value: 'active', child: Text('فعال')),
                    DropdownMenuItem(value: 'paused', child: Text('موقوف مؤقتًا')),
                    DropdownMenuItem(value: 'archived', child: Text('مؤرشف')),
                  ],
                  onChanged: (value) => setLocal(() => status = value ?? status),
                ),
                SwitchListTile.adaptive(contentPadding: EdgeInsets.zero, title: const Text('سريع التلف'), value: perishable, onChanged: (v) => setLocal(() => perishable = v)),
                SwitchListTile.adaptive(contentPadding: EdgeInsets.zero, title: const Text('تتبع الصلاحية'), value: expiry, onChanged: (v) => setLocal(() => expiry = v)),
                SwitchListTile.adaptive(contentPadding: EdgeInsets.zero, title: const Text('يسمح بالبدائل'), value: substitution, onChanged: (v) => setLocal(() => substitution = v)),
              ],
            ),
          ),
        ),
        actions: [
          if (product != null) TextButton.icon(
            icon: const Icon(Icons.delete_outline), label: const Text('حذف المنتج'),
            onPressed: () async {
              final removed = await showDialog<String>(context: context, barrierDismissible: false,
                builder: (_) => GroceryRemoveProductDialog(repository: repository,
                  productId: s(product['id']), productName: s(product['name_ar'])));
              if (removed != null && context.mounted) {
                productRemoved = true;
                showAdminSnack(context, removed == 'archived' ? 'أُزيل المنتج من القائمة وحُفظ سجله.' : 'تم حذف المنتج.');
                Navigator.pop(context, false);
              }
            },
          ),
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')),
          FilledButton(
            key: const Key('grocery-product-save'),
            onPressed: () {
              // An empty field takes its default; a number that cannot be read is refused, never replaced by it.
              if ([step, reorder, if (saleType == 'weight') tolerance]
                  .any((c) => c.text.trim().isNotEmpty && parseAdminDecimal(c.text) == null)) {
                showAdminSnack(context, 'تحقق من الأرقام. استخدم النقطة للكسور، مثل 0.5.', error: true);
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    ),
  );
  if (productRemoved) return true;
  if (result != true) return false;
  if (name.text.trim().isEmpty || sku.text.trim().isEmpty) {
    if (context.mounted) showAdminSnack(context, 'أكمل اسم المنتج وSKU.', error: true);
    return false;
  }
  if (status == 'active' && (product == null || !productCanBeActivated(product))) {
    if (context.mounted) {
      showAdminSnack(
        context,
        product == null
            ? 'احفظ المنتج أولًا كمسودة، حدّد سعرًا موجبًا، ثم فعّله.'
            : 'لا يمكن تفعيل المنتج قبل تحديد سعر بيع موجب.',
        error: true,
      );
    }
    return false;
  }
  try {
    final saved = await repository.saveGroceryProduct({
      if (product != null) 'product_id': s(product['id']),
      'name_ar': name.text.trim(),
      'sku': sku.text.trim(),
      'category_id': categoryId,
      'sale_type': saleType,
      'unit_code': unit,
      'quantity_step': parseAdminDecimal(step.text) ?? 1,
      'weight_tolerance_percent': parseAdminDecimal(tolerance.text) ?? 10,
      'reorder_level': parseAdminDecimal(reorder.text) ?? 0,
      'description_ar': description.text.trim(),
      'track_expiry': expiry,
      'perishable': perishable,
      'allow_substitution': substitution,
      'status': status,
    });
    final savedProduct = mapOf(saved['product']);
    final productId = s(savedProduct['id'], s(product?['id']));
    if (productId.isEmpty) throw const AdminApiException('GROCERY_PRODUCT_SAVE_FAILED');

    AdminApiException? imageError;
    try {
      if (pendingImagePath != null) {
        await repository.uploadGroceryProductImage(productId, pendingImagePath!);
      } else if (removeImage && currentImageUrl.isNotEmpty) {
        await repository.deleteGroceryProductImage(productId);
      }
    } on AdminApiException catch (error) {
      imageError = error;
    } finally {
      final tempPath = pendingImagePath;
      if (tempPath != null) {
        try {
          final file = File(tempPath);
          if (await file.exists()) await file.delete();
        } catch (_) {
          // Cache cleanup is best effort.
        }
      }
    }

    if (context.mounted) {
      if (imageError != null) {
        showAdminSnack(
          context,
          'تم حفظ المنتج، لكن الصورة لم تُحفظ: ${adminErrorText(imageError)}',
          error: true,
        );
      } else {
        showAdminSnack(
          context,
          pendingImagePath != null
              ? 'تم حفظ المنتج وصورته.'
              : removeImage
                  ? 'تم حفظ المنتج وحذف صورته.'
                  : 'تم حفظ المنتج.',
        );
      }
    }
    // Base product save succeeded. Refresh the list even if only the image step failed.
    return true;
  } on AdminApiException catch (e) {
    final tempPath = pendingImagePath;
    if (tempPath != null) {
      try {
        final file = File(tempPath);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    if (context.mounted) showAdminSnack(context, adminErrorText(e), error: true);
    return false;
  }
}

Future<bool> _showPriceDialog(
  BuildContext context,
  AdminRepository repository,
  Map<String, dynamic> product,
) async {
  final list = TextEditingController(text: product['list_price_syp'] == null ? '' : moneyInput(product['list_price_syp']));
  final member = TextEditingController(text: product['member_price_syp'] == null ? '' : moneyInput(product['member_price_syp']));
  final cost = TextEditingController(text: product['current_cost_syp'] == null ? '' : moneyInput(product['current_cost_syp']));
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('تسعير ${s(product['name_ar'])}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: list, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر العادي')),
          const SizedBox(height: 8),
          TextField(controller: member, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'سعر عضو JOVX')),
          const SizedBox(height: 8),
          TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'تكلفة الشراء')),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ السعر')),
      ],
    ),
  );
  if (ok != true) return false;
  final listValue = parseMoney(list.text);
  final memberValue = member.text.trim().isEmpty ? null : parseMoney(member.text);
  final costValue = cost.text.trim().isEmpty ? null : parseMoney(cost.text);
  if ((member.text.trim().isNotEmpty && memberValue == null) || (cost.text.trim().isNotEmpty && costValue == null) || !isValidGroceryPricing(listPriceSyp: listValue, memberPriceSyp: memberValue, costPriceSyp: costValue)) {
    if (context.mounted) showAdminSnack(context, 'تحقق من الأسعار.', error: true);
    return false;
  }
  try {
    await repository.setGroceryPrice({
      'product_id': s(product['id']),
      'list_price_syp': listValue,
      'member_price_syp': memberValue,
      'cost_price_syp': ?costValue,
    });
    if (context.mounted) showAdminSnack(context, 'تم تحديث السعر.');
    return true;
  } on AdminApiException catch (e) {
    if (context.mounted) showAdminSnack(context, adminErrorText(e), error: true);
    return false;
  }
}

Future<bool> _showReceiveDialog(
  BuildContext context,
  AdminRepository repository,
  List<Map<String, dynamic>> products,
) async {
  if (products.isEmpty) return false;
  final saved = await showDialog<bool>(
    context: context, barrierDismissible: false,
    builder: (_) => GroceryReceiveDialog(repository: repository, products: products),
  );
  if (saved == true && context.mounted) showAdminSnack(context, 'تم إدخال البضاعة للمخزون.');
  return saved == true;
}


String _qty(dynamic value) {
  final n = d(value);
  if (n == n.roundToDouble()) return n.toInt().toString();
  return n.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

String _unitArabic(String unit) => switch (unit) {
      'kg' => 'كغ',
      'g' || 'gram' => 'غ',
      'pack' => 'ربطة',
      'bottle' => 'عبوة',
      'box' => 'علبة',
      'liter' => 'لتر',
      'ml' => 'مل',
      'tray' => 'صينية',
      'bundle' => 'ربطة',
      _ => 'حبة',
    };
