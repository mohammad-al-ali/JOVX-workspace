import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../renewal_requests/domain/renewal_request.dart';
import '../renewal_requests/presentation/renewal_request_providers.dart';
import '../members/membership_invite_dialog.dart';
import '../../core/focus/admin_focus.dart';
import 'package:flutter/material.dart';
import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';

enum CommerceTaskSource { review, inventory, videos, scratch, draws,
  groceryOverview, groceryProducts, groceryInventory, applications, renewals }

/// `videos` (watch-and-earn) is left out everywhere: owner decision 2026-12-14.
Set<CommerceTaskSource> homeTaskSources(AdminFocus focus) => switch (focus) {
  AdminFocus.administratorOne || AdminFocus.administratorTwo => CommerceTaskSource.values.toSet()..remove(CommerceTaskSource.videos),
  AdminFocus.commerce => {CommerceTaskSource.review, CommerceTaskSource.inventory, CommerceTaskSource.scratch, CommerceTaskSource.draws},
  AdminFocus.pointsStore => {CommerceTaskSource.inventory, CommerceTaskSource.scratch, CommerceTaskSource.draws},
  AdminFocus.grocery => {CommerceTaskSource.groceryOverview, CommerceTaskSource.groceryProducts, CommerceTaskSource.groceryInventory},
  AdminFocus.membershipSupport => {CommerceTaskSource.applications, CommerceTaskSource.renewals},
};

/// Independent reads: a rewards outage must not hide pending product reviews.
class CommerceTasksController extends ChangeNotifier {
  CommerceTasksController(this.repository, this.capabilities, {this.focus = AdminFocus.commerce, this.renewals});
  final AdminFocus focus;
  final AdminRepository repository;
  /// Pending renewal requests on Spring; read lazily so a missing scope only
  /// fails this one source.
  final RenewalRequestRepository Function()? renewals;
  final AdminCapabilities capabilities;
  final data = <CommerceTaskSource, Map<String, dynamic>>{};
  final errors = <CommerceTaskSource, String>{};
  final pending = <CommerceTaskSource, Future<void>>{};
  final attempted = <CommerceTaskSource, DateTime>{};
  bool _disposed = false;

  Iterable<CommerceTaskSource> get sources => homeTaskSources(focus).where((source) =>
    capabilities.allows(switch (source) {
      CommerceTaskSource.review || CommerceTaskSource.inventory => AdminCapability.storeCatalog,
      CommerceTaskSource.videos => AdminCapability.ads,
      CommerceTaskSource.scratch => AdminCapability.dailyRewards,
      CommerceTaskSource.draws => AdminCapability.rewards,
      CommerceTaskSource.groceryOverview || CommerceTaskSource.groceryProducts || CommerceTaskSource.groceryInventory => AdminCapability.groceryManagement,
      CommerceTaskSource.applications || CommerceTaskSource.renewals => AdminCapability.membershipReview,
    }));

  Future<void> refresh({bool force = false}) async {
    await Future.wait(sources.map((source) => _refreshSource(source, force: force)));
  }

  Future<void> refreshOnly(Set<CommerceTaskSource> affected) async {
    await Future.wait(sources.where(affected.contains)
        .map((source) => _refreshSource(source, force: true)));
  }

  Future<void> afterVisit(AdminDestinationId destination) => refreshOnly(switch (destination) {
    AdminDestinationId.storeReview => {CommerceTaskSource.review, CommerceTaskSource.inventory},
    AdminDestinationId.storeProducts || AdminDestinationId.storeInventory => {CommerceTaskSource.inventory},
    AdminDestinationId.ads => {CommerceTaskSource.videos},
    AdminDestinationId.dailyRewards => {CommerceTaskSource.scratch},
    AdminDestinationId.rewards => {CommerceTaskSource.draws},
    AdminDestinationId.groceryProducts || AdminDestinationId.groceryManagement =>
      {CommerceTaskSource.groceryOverview, CommerceTaskSource.groceryProducts, CommerceTaskSource.groceryInventory},
    AdminDestinationId.groceryInventory => {CommerceTaskSource.groceryInventory, CommerceTaskSource.groceryProducts},
    AdminDestinationId.membershipReview => {CommerceTaskSource.applications},
    AdminDestinationId.membershipRenewals => {CommerceTaskSource.renewals},
    AdminDestinationId.members => {CommerceTaskSource.applications, CommerceTaskSource.renewals},
    _ => <CommerceTaskSource>{},
  });

  Future<void> _refreshSource(CommerceTaskSource source, {required bool force}) async {
    final running = pending[source];
    if (running != null) {
      await running;
      if (force && !_disposed) await _refreshSource(source, force: true);
      return;
    }
    if (_disposed) return;
    final last = attempted[source];
    final interval = const {CommerceTaskSource.review, CommerceTaskSource.applications, CommerceTaskSource.renewals}.contains(source) ? 15 : 60;
    if (!force && last != null && DateTime.now().difference(last).inSeconds < interval) return;
    attempted[source] = DateTime.now();
    final task = _load(source);
    pending[source] = task;
    _notify();
    await task;
    pending.remove(source);
    _notify();
  }

  Future<void> _load(CommerceTaskSource source) async {
    try {
      final result = await switch (source) {
        CommerceTaskSource.review => repository.productReview(),
        CommerceTaskSource.inventory => repository.inventory(section: focus.isFullAdministrator ? 'all' : focus == AdminFocus.pointsStore ? 'points' : 'general'),
        CommerceTaskSource.videos => repository.adsOverview(),
        CommerceTaskSource.scratch => repository.dailyRewardsOverview(),
        CommerceTaskSource.draws => repository.rewardsOverview(),
        CommerceTaskSource.groceryOverview => repository.groceryOverview(),
        CommerceTaskSource.groceryProducts => repository.groceryProducts(),
        CommerceTaskSource.groceryInventory => repository.groceryInventory(),
        CommerceTaskSource.applications => repository.membershipApplications(status: 'pending'),
        CommerceTaskSource.renewals => _pendingRenewals(),
      };
      if (_disposed) return;
      data[source] = result;
      errors.remove(source);
    } catch (e) {
      if (!_disposed) errors[source] = e is AdminApiException ? adminErrorText(e) : 'تعذر تحميل هذه المهام.';
    }
  }

  Future<Map<String, dynamic>> _pendingRenewals() async {
    final page = await renewals!().list();
    return {'rows': [for (final row in page.items) {'id': row.id}], 'has_more': page.hasMore};
  }

  List<Map<String, dynamic>> get reviews => mapList(data[CommerceTaskSource.review]?['pending']);
  int get emptyStock => mapList(data[CommerceTaskSource.inventory]?['products']).where((p) =>
    p['status'] == 'published' && i(p['stock_qty']) <= 0 &&
    (focus.isFullAdministrator || focus == AdminFocus.pointsStore || !b(mapOf(p['specs'])['reward_only'])) && mapOf(p['specs'])['admin_removed_at'] == null).length;
  int get unfinishedVideos => mapList(data[CommerceTaskSource.videos]?['campaigns']).where((c) =>
    c['campaign_type'] == 'rewarded_video' && const {'draft', 'paused'}.contains(c['status'])).length;
  int get openDraws => mapList(data[CommerceTaskSource.draws]?['cycles']).where((c) =>
    const {'draft', 'open', 'locked', 'drawing'}.contains(c['status'])).length;
  String get scratchSummary {
    final snapshot = data[CommerceTaskSource.scratch] ?? {};
    final health = mapOf(snapshot['health']);
    if (mapOf(snapshot['program'])['enabled'] == false) return 'امسح واربح متوقف — راجع حالة التشغيل';
    if (health['default_campaign_ready'] != true || health['fallback_ready'] != true) return 'الجوائز اليومية أو الجائزة الاحتياطية تحتاج مراجعة';
    final low = i(health['low_stock_rewards']);
    return low > 0 ? '$low جوائز مخزونها منخفض' : 'الجوائز اليومية جاهزة — إدارة الجوائز والحملات';
  }
  int countRows(CommerceTaskSource source) {
    final rows = data[source]?['rows'];
    return rows is List ? rows.length : 0;
  }
  int get expiredLots {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    return mapList(data[CommerceTaskSource.groceryInventory]?['lots']).where((lot) {
      final expiry = DateTime.tryParse(s(lot['expiry_date']));
      final quantity = num.tryParse(s(lot['on_hand_quantity'])) ?? 0;
      return quantity > 0 && expiry != null && DateTime.utc(expiry.year, expiry.month, expiry.day).isBefore(today);
    }).length;
  }
  void _notify() { if (!_disposed) notifyListeners(); }
  @override
  void dispose() { _disposed = true; super.dispose(); }
}

class CommerceHomeTasks extends StatefulWidget {
  const CommerceHomeTasks({super.key, required this.repository, required this.capabilities, required this.onOpen, this.focus = AdminFocus.commerce});
  final AdminFocus focus;
  final AdminRepository repository;
  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpen;
  @override
  State<CommerceHomeTasks> createState() => CommerceHomeTasksState();
}

class CommerceHomeTasksState extends State<CommerceHomeTasks> {
  late final CommerceTasksController controller;
  bool opening = false;
  @override
  void initState() {
    super.initState();
    controller = CommerceTasksController(widget.repository, widget.capabilities, focus: widget.focus,
        renewals: () => ProviderScope.containerOf(context, listen: false).read(renewalRequestRepositoryProvider))..addListener(_changed);
    controller.refresh();
  }
  void _changed() { if (mounted) setState(() {}); }
  Future<void> refresh({bool force = true}) => controller.refresh(force: force);
  @override
  void dispose() { controller.removeListener(_changed); controller.dispose(); super.dispose(); }
  Future<void> open(AdminDestinationId destination, {bool video = false}) async {
    if (opening) return;
    setState(() => opening = true);
    try {
      await widget.onOpen(AdminRouteIntent(destination, payload: {
        ...widget.focus.routePayload, if (video) 'rewarded_only': true,
      }));
    } finally {
      if (mounted) { setState(() => opening = false); await controller.afterVisit(destination); }
    }
  }

  Widget section(CommerceTaskSource source, String title, String summary,
      AdminDestinationId destination, {bool video = false, List<Widget> details = const []}) {
    final error = controller.errors[source];
    final hasData = controller.data.containsKey(source);
    final loading = controller.pending.containsKey(source);
    return Card(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ListTile(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(error != null ? 'تعذر التحديث؛ أعد المحاولة لمعرفة المهام الحالية.' : !hasData ? 'جارٍ تحميل المهام…' : summary),
        trailing: const Icon(Icons.chevron_left),
        onTap: opening ? null : () => open(destination, video: video)),
      if (loading) const LinearProgressIndicator(minHeight: 2),
      if (error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [Expanded(child: Text(error)), TextButton(
          onPressed: loading ? null : () => controller.refreshOnly({source}), child: const Text('إعادة المحاولة'))])),
      if (hasData && error == null) ...details,
    ]));
  }

  Widget actionCard(String title, String description, AdminDestinationId destination, AdminCapability capability) {
    if (!widget.capabilities.allows(capability)) return const SizedBox.shrink();
    return Card(child: ListTile(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(description), trailing: const Icon(Icons.chevron_left),
      onTap: opening ? null : () => open(destination)));
  }

  List<Widget> memberPreviews(CommerceTaskSource source, AdminDestinationId destination) => [
    for (final row in mapList(controller.data[source]?['rows']).take(3)) ListTile(
      title: Text(s(row['member_name'], 'طلب عضوية')),
      subtitle: Text(s(row['member_number'], s(row['plan_code']))),
      trailing: const Text('مراجعة'), onTap: opening ? null : () => open(destination)),
  ];

  @override
  Widget build(BuildContext context) {
    final sources = controller.sources.toSet();
    return Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (widget.focus == AdminFocus.pointsStore) ...[
          actionCard('منتجات متجر النقاط', 'إضافة المنتجات والقسائم وتعديلها وصورها وأسعارها بالنقاط', AdminDestinationId.storeProducts, AdminCapability.storeCatalog),
          actionCard('إعدادات النقاط', 'تشغيل النقاط وإدارة قنوات الكسب والاستبدال', AdminDestinationId.points, AdminCapability.points),
        ],
        if (sources.contains(CommerceTaskSource.groceryOverview)) section(CommerceTaskSource.groceryOverview,
          'تشغيل دكان الحارة', b(mapOf(controller.data[CommerceTaskSource.groceryOverview]?['store'])['accepts_orders'])
            ? 'الدكان يستقبل الطلبات — فتح أدوات التشغيل' : 'استقبال الطلبات متوقف — فتح أدوات التشغيل', AdminDestinationId.groceryProducts),
        if (widget.focus.isFullAdministrator || widget.focus == AdminFocus.grocery) actionCard('إعدادات الدكان', 'واتساب الأرشفة وعنوان الاستلام', AdminDestinationId.groceryManagement, AdminCapability.groceryManagement),
        if (sources.contains(CommerceTaskSource.groceryProducts)) section(CommerceTaskSource.groceryProducts,
          'منتجات الدكان والتصنيفات', '${controller.countRows(CommerceTaskSource.groceryProducts)} منتجًا ضمن البيانات المحمّلة — إضافة المنتجات وتعديل أسعارها وصورها', AdminDestinationId.groceryProducts),
        if (sources.contains(CommerceTaskSource.groceryInventory)) ...[
          section(CommerceTaskSource.groceryInventory, 'المخزون والصلاحية', '${controller.expiredLots} دفعات بكمية موجبة منتهية الصلاحية — مراجعة الموجود والمحجوز والتالف', AdminDestinationId.groceryInventory),
          actionCard('إضافة بضاعة وتصحيح الكميات', 'افتح المخزون ثم إضافة بضاعة أو اختر المنتج لتسجيل التالف والمرتجع وتصحيح الكمية', AdminDestinationId.groceryInventory, AdminCapability.groceryManagement),
        ],
        if (sources.contains(CommerceTaskSource.applications)) section(CommerceTaskSource.applications,
          'طلبات العضوية الجديدة', '${controller.countRows(CommerceTaskSource.applications)} طلبًا بانتظار المراجعة ضمن البيانات المحمّلة', AdminDestinationId.membershipReview,
          details: memberPreviews(CommerceTaskSource.applications, AdminDestinationId.membershipReview)),
        if (sources.contains(CommerceTaskSource.renewals)) section(CommerceTaskSource.renewals,
          'طلبات تجديد العضوية', '${controller.countRows(CommerceTaskSource.renewals)} طلب تجديد ضمن البيانات المحمّلة — افتح القائمة لاستكمال المراجعة', AdminDestinationId.membershipRenewals,
          details: memberPreviews(CommerceTaskSource.renewals, AdminDestinationId.membershipRenewals)),
        if (widget.focus.isFullAdministrator || widget.focus == AdminFocus.membershipSupport) ...[
          actionCard('البطاقات والتفعيل', 'فتح مخزون البطاقات وإدارة حالتها وربطها', AdminDestinationId.cards, AdminCapability.cardsRead),
          if (widget.capabilities.allows(AdminCapability.activationCodes)) Card(child: ListTile(
            title: const Text('إضافة عضو · رمز تفعيل', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('إنشاء دعوة عضوية جديدة من الرئيسية'),
            trailing: const Icon(Icons.person_add_alt_1),
            onTap: opening ? null : () async {
              setState(() => opening = true);
              try { await showMembershipInvite(context, widget.repository); }
              finally { if (mounted) { setState(() => opening = false); await controller.refreshOnly({CommerceTaskSource.applications}); } }
            })),
          actionCard('الأعضاء وأفراد العائلة', 'مراجعة بيانات الأعضاء وبطاقاتهم وإضافة أفراد العائلة', AdminDestinationId.members, AdminCapability.membersRead),
          actionCard('رموز التفعيل', 'فتح أدوات رموز التفعيل للعضوية', AdminDestinationId.activationCodes, AdminCapability.activationCodes),
        ],
        if (sources.contains(CommerceTaskSource.review)) section(CommerceTaskSource.review,
          'منتجات الشركاء بانتظار المراجعة',
          controller.reviews.isEmpty ? 'لا توجد منتجات بانتظار المراجعة ضمن البيانات المحمّلة' : '${controller.reviews.length} منتجًا يحتاج قرارك',
          AdminDestinationId.storeReview,
          details: [for (final product in controller.reviews.take(3)) ListTile(
            leading: const Icon(Icons.rate_review_outlined),
            title: Text(s(product['name'], 'منتج جديد')),
            subtitle: Text(s(product['seller_name'], 'منتج شريك')),
            trailing: const Text('مراجعة'),
            onTap: opening ? null : () => open(AdminDestinationId.storeReview)),
            if (controller.reviews.length > 3) TextButton(onPressed: opening ? null : () => open(AdminDestinationId.storeReview), child: const Text('عرض جميع المنتجات للمراجعة'))]),
        if (sources.contains(CommerceTaskSource.inventory)) section(CommerceTaskSource.inventory,
          'المخزون والتوفر', '${controller.emptyStock} منتجًا منشورًا نفد مخزونه ضمن البيانات المحمّلة', AdminDestinationId.storeInventory),
        if (sources.any((s) => const {CommerceTaskSource.videos, CommerceTaskSource.scratch, CommerceTaskSource.draws}.contains(s)))
          Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text('المكافآت — متابعة مشتركة بين مسؤولي الإدارة', style: const TextStyle(fontWeight: FontWeight.w800))),
        if (sources.contains(CommerceTaskSource.videos)) section(CommerceTaskSource.videos,
          'شاهد واربح', '${controller.unfinishedVideos} فيديو مسودة أو متوقف — مراجعة الرفع والدفع والتشغيل', AdminDestinationId.ads, video: true),
        if (sources.contains(CommerceTaskSource.scratch)) section(CommerceTaskSource.scratch,
          'امسح واربح', controller.scratchSummary, AdminDestinationId.dailyRewards),
        if (sources.contains(CommerceTaskSource.draws)) section(CommerceTaskSource.draws,
          'السحوبات والجوائز', '${controller.openDraws} سحوبات غير مكتملة — التجهيز أو متابعة السحب', AdminDestinationId.rewards),
      ]));
  }
}
