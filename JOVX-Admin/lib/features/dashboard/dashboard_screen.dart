import 'commerce_home_tasks.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/focus/admin_focus.dart';
import '../../core/focus/admin_staff_banner.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_load_problem.dart';
import '../../widgets/admin_weekly_records.dart';
import '../../widgets/admin_widgets.dart';
import '../grocery/grocery_admin_screen.dart';
import '../store/store_admin_screen.dart';
import '../support/presentation/support_ticket_screen.dart';
import '../support/support_providers.dart';
import 'home_needs.dart';
import 'home_needs_controller.dart';
import 'home_task_strings.dart';
import 'home_work_controller.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.repository,
    required this.capabilities,
    this.active = true,
    this.historyOnly = false,
    this.recordSellerType,
    this.recordStatus,
    this.focus,
    this.onOpenDestination,
  });

  final AdminRepository repository;
  final AdminCapabilities capabilities;
  final bool active;
  final bool historyOnly;
  final String? recordSellerType;
  final String? recordStatus;
  final AdminFocus? focus;
  final AdminDestinationOpener? onOpenDestination;

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  late final HomeWorkController work;
  late final List<HomeWorkSection> sections;
  HomeWorkSection? selected;
  Timer? timer;
  bool foreground = true;
  final commerceTasksKey = GlobalKey<CommerceHomeTasksState>();
  final needsKey = GlobalKey<HomeNeedsState>();

  /// An administrator without a focus account gets the summary of waiting work.
  bool get needsHome => !widget.historyOnly && widget.focus == null && widget.onOpenDestination != null;
  bool get staffHome => !widget.historyOnly && widget.focus != null && widget.onOpenDestination != null;

  @override
  void initState() {
    super.initState();
    work = HomeWorkController(
      widget.repository,
      support: () => ProviderScope.containerOf(context, listen: false).read(adminSupportRepositoryProvider),
    )..addListener(_changed);
    // The points store has no work queue on Home: its focus account gets none.
    sections = widget.focus == AdminFocus.pointsStore
        ? <HomeWorkSection>[]
        : HomeWorkSection.values
            .where((s) => s.isShown && widget.capabilities.allows(s.capability))
            .toList();
    final preferred = widget.focus?.isFullAdministrator == true
        ? HomeWorkSection.generalStore
        : widget.focus == AdminFocus.membershipSupport
        ? HomeWorkSection.support
        : widget.focus == AdminFocus.commerce
        ? HomeWorkSection.generalStore
        : HomeWorkSection.grocery;
    if (sections.remove(preferred)) sections.insert(0, preferred);
    selected = sections.firstOrNull;
    WidgetsBinding.instance.addObserver(this);
    unawaited(refresh());
    timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _refreshVisible(),
    );
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) _refreshVisible();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground) _refreshVisible();
  }

  void _refreshVisible() {
    // Preserve the historical page while reading it.
    if (widget.historyOnly) return;
    if (widget.active &&
        foreground &&
        ModalRoute.of(context)?.isCurrent != false) {
      unawaited(refresh(force: false));
    }
  }

  Future<void> refresh({bool force = true}) async {
    final section = selected;
    await Future.wait<void>([
      if (section != null) work.refresh(section),
      if (staffHome && commerceTasksKey.currentState != null) commerceTasksKey.currentState!.refresh(force: force),
      if (needsKey.currentState != null) needsKey.currentState!.refresh(force: force),
    ]);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    work.removeListener(_changed);
    work.dispose();
    super.dispose();
  }

  /// The staff banner, its shortcuts and the home tasks of the focus account.
  List<Widget> _staffHeader(bool history) => [
      if (!history && widget.focus != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Padding(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.focus!.showsBanner) ...[
                  AdminStaffBanner(focus: widget.focus!),
                  const SizedBox(height: 8),
                ],
                if (widget.onOpenDestination != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final entry in widget.focus!.actions.entries)
                        // The `ads` shortcut is labelled as the rewarded
                        // videos one, so it hides with them.
                        if (!const {
                              AdminDestinationId.storeOrders,
                              AdminDestinationId.groceryToday,
                              AdminDestinationId.supportWaiting,
                            }.contains(entry.key) &&
                            !AdminDestinationRegistry.isHidden(
                              entry.key,
                              payload: const {'rewarded_only': true},
                            ))
                          AdminFocusGlow(
                            enabled: true,
                            child: OutlinedButton(
                              onPressed: () =>
                                  widget.onOpenDestination!(
                                    AdminRouteIntent(
                                      entry.key,
                                      payload:
                                          widget.focus!.routePayload,
                                    ),
                                  ),
                              child: Text(entry.value),
                            ),
                          ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      if (!history && needsHome) ...[
        HomeNeeds(key: needsKey, capabilities: widget.capabilities, onOpen: widget.onOpenDestination!),
      ],
      if (staffHome) CommerceHomeTasks(
        key: commerceTasksKey, repository: widget.repository,
        capabilities: widget.capabilities, focus: widget.focus!, onOpen: widget.onOpenDestination!),
  ];

  @override
  Widget build(BuildContext context) {
    final section = selected;
    if (section == null &&
        !widget.historyOnly &&
        widget.focus == AdminFocus.pointsStore) {
      // The points store has no orders queue on Home any more (its work is
      // in the «متجر النقاط» tab): the shortcuts and tasks stay, with a note.
      return _pullable([
        ..._staffHeader(false),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'طلبات متجر النقاط وتسليمها في تبويب «متجر النقاط» بالأسفل.',
            key: Key('points-store-home-note'),
          ),
        ),
      ]);
    }
    if (section == null && needsHome &&
        HomeNeed.values.any((need) => widget.capabilities.allows(need.capability))) {
      return _pullable(_staffHeader(false));
    }
    if (section == null) {
      return const Center(
        child: Text('لا توجد قوائم متابعة ضمن صلاحيات هذا الحساب.'),
      );
    }
    final data = work.snapshots[section];
    final error = work.errors[section];
    final history = widget.historyOnly;
    final rows = homeRows(section, data ?? {});
    final visible = rows
        .where((row) => widget.recordSellerType == null || mapList(row['suborders']).any((sub) =>
          widget.recordSellerType == 'partner' ? sub['seller_type'] == 'partner' : sub['seller_type'] != 'partner'))
        .where((row) => widget.recordStatus == null || (widget.recordStatus == 'cancelled'
          ? const {'cancelled','refunded'}.contains(row['status']) : const {'completed','delivered'}.contains(row['status'])))
        .where(
          (row) => section == HomeWorkSection.support
              ? (history
                    ? row['status'] == 'closed'
                    : row['status'] != 'closed')
              : homeMatches(section, row, history ? 'history' : 'active'),
        )
        .toList();
    final busy = work.busy(section);

    // The administrator's Home is one page: pulled down anywhere, it is read
    // again.
    if (needsHome && section == HomeWorkSection.support) {
      return _pullable([
        ..._staffHeader(false),
        ..._queueHeading(section, history: false),
        if (data == null)
          error != null
              ? AdminLoadProblem(
                  message: error,
                  compact: true,
                  onRetry: busy ? null : refresh,
                )
              : const Center(child: CircularProgressIndicator())
        else if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(HomeTaskStrings.supportQueueEmpty),
          )
        else
          for (final row in visible)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _queueCard(section, row),
            ),
      ]);
    }

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._staffHeader(history),
              ..._queueHeading(section, history: history),
            ],
          ),
        ),
      ],
      body: Column(
        children: [
          Expanded(
            child: data == null
                // A quiet retry keeps the reason on screen instead of blinking.
                ? error != null
                      ? AdminLoadProblem(message: error, compact: needsHome, onRetry: busy ? null : refresh)
                      : const Center(child: CircularProgressIndicator())
                : section.isStore
                ? StoreOrderQueue(
                    repository: widget.repository,
                    data: {...data, 'orders': visible},
                    activeOnly: !history,
                    emptyMessage: history
                        ? 'لا توجد سجلات محمّلة'
                        : 'لا توجد طلبات معلّقة حالياً',
                    onRefresh: () => work.refresh(section, afterAction: true),
                  )
                : _list(section, visible, history),
          ),
          if (section.isStore && data?['has_more'] == true)
            TextButton(
              onPressed: busy ? null : () => work.loadOlderStoreOrders(section),
              child: Text(
                history ? 'تحميل طلبات أقدم' : 'تحميل المزيد من الطلبات',
              ),
            ),
        ],
      ),
    );
  }

  /// Keeps a short page draggable, so pulling it down reads it again.
  Widget _pullable(List<Widget> children) => RefreshIndicator(
    onRefresh: refresh,
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  /// The queue's title, when it was read and what went wrong.
  List<Widget> _queueHeading(HomeWorkSection section, {required bool history}) {
    final data = work.snapshots[section];
    final error = work.errors[section];
    final busy = work.busy(section);
    final updated = work.updatedAt[section];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              history
                  ? 'سجل ${section.label}'
                  : widget.focus == AdminFocus.commerce && section == HomeWorkSection.generalStore
                  ? 'طلبات المتجر العام والشركاء'
                  : needsHome
                  ? (section == HomeWorkSection.support ? HomeTaskStrings.supportQueue : 'طلبات ${section.label}')
                  : 'مهامك وطلباتك',
              style: needsHome
                  ? Theme.of(context).textTheme.titleMedium
                  : const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AdminPalette.forest,
                    ),
            ),
            if (!needsHome) Text(
              !history &&
                      section == HomeWorkSection.grocery &&
                      data != null
                  ? (b(mapOf(data['store'])['accepts_orders'])
                        ? 'الدكان مفتوح لاستقبال الطلبات'
                        : 'استقبال الطلبات متوقف')
                  : history
                  ? 'السجلات من السبت إلى الجمعة'
                  : section == HomeWorkSection.support
                  ? 'رسائل العملاء المفتوحة بانتظار المتابعة'
                  : 'طلبات ${section.label} التي تحتاج متابعة',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      // Without data the body says it loads or why it could not.
      if (data != null) Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Text(
          busy
              ? 'جارٍ تحديث ${section.label}…'
              : updated == null
              ? 'لم تُحمّل البيانات بعد'
              : 'آخر تحديث ${TimeOfDay.fromDateTime(updated).format(context)}${history ? ' · السجلات من السبت إلى الجمعة' : section == HomeWorkSection.support ? ' · ${HomeTaskStrings.supportQueueNote}' : ' · طلبات تحتاج متابعة'}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      if (busy && data != null)
        const LinearProgressIndicator(minHeight: 2),
      if (error != null && data != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'تعذر التحديث؛ هذه آخر بيانات محمّلة. $error',
                  style: const TextStyle(color: AdminPalette.warning),
                ),
              ),
              TextButton(
                onPressed: busy ? null : refresh,
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _queueCard(HomeWorkSection section, Map<String, dynamic> row) {
    if (section == HomeWorkSection.grocery) {
      return GroceryHomeOrderCard(
        key: ValueKey(row['id']),
        repository: widget.repository,
        order: row,
        onRefresh: () => work.refresh(section, afterAction: true),
      );
    }
    final member = mapOf(row['member']);
    final unread = i(row['unread_count']);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          child: unread > 0
              ? Text('$unread')
              : const Icon(Icons.support_agent),
        ),
        title: Text(
          s(row['subject'], 'رسالة دعم'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${s(member['full_name'], 'عضو')} · ${statusArabic(s(row['status']))}\n${dateTimeText(row['last_message_at'])}',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SupportTicketScreen(
                ticketId: s(row['id']),
              ),
            ),
          );
          if (mounted) await work.refresh(section, afterAction: true);
        },
      ),
    );
  }

  Widget _list(
    HomeWorkSection section,
    List<Map<String, dynamic>> rows,
    bool history,
  ) {
    Widget card(BuildContext context, int index) =>
        _queueCard(section, rows[index]);

    return RefreshIndicator(
      onRefresh: refresh,
      child: rows.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (needsHome && !history)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(HomeTaskStrings.supportQueueEmpty),
                  )
                else
                  EmptyState(
                    history
                        ? 'لا توجد سجلات محمّلة'
                        : 'لا توجد مهام معلّقة حالياً',
                  ),
              ],
            )
          : history
          ? AdminWeeklyList(
              rows: rows,
              storageKey: 'home-${section.name}',
              dateFields: section == HomeWorkSection.support
                  ? const ['last_message_at', 'created_at']
                  : const ['created_at'],
              needsAction: (row) =>
                  section == HomeWorkSection.support &&
                  row['status'] != 'closed',
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemBuilder: card,
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: rows.length,
              itemBuilder: card,
            ),
    );
  }
}
