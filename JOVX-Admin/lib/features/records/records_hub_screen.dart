import '../daily_rewards/daily_delivery_admin_screen.dart';
import 'package:flutter/material.dart';
import '../../core/access/admin_capabilities.dart';
import '../../core/access/admin_feature_visibility.dart';
import '../../core/focus/admin_focus.dart';
import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../ads/ads_admin_screen.dart';
import '../daily_rewards/daily_rewards_admin_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../grocery/grocery_weekly_register.dart';
import '../members/members_screen.dart';
import '../members/renewal_review_screen.dart';
import '../../core/navigation/admin_destination.dart';
import '../admin_notifications/presentation/admin_notifications_screen.dart';
import 'legacy_partner_records_picker.dart';
import '../points/points_control_screen.dart';
import '../rewards/rewards_admin_screen.dart';
import 'record_register_screen.dart';
import 'records_hub_strings.dart';
import 'records_model.dart';
import 'source_records_screen.dart';

class RecordsHubScreen extends StatefulWidget {
  const RecordsHubScreen({super.key, required this.repository, required this.capabilities, this.onOpenDestination});
  final AdminRepository repository;
  final AdminCapabilities capabilities;
  /// Opens the destination a notification is about (the shell's opener).
  final AdminDestinationOpener? onOpenDestination;
  @override
  State<RecordsHubScreen> createState() => RecordsHubScreenState();
}

class RecordsHubScreenState extends State<RecordsHubScreen> {
  final search = TextEditingController();
  // Records load only when opened. Every record screen owns refresh/retry.
  Future<void> refresh() async { if (mounted) setState(() {}); }
  @override
  void dispose() { search.dispose(); super.dispose(); }
  bool can(AdminCapability c) => widget.capabilities.allows(c);
  Widget framed(String title, Widget child) => Scaffold(appBar: AppBar(title: Text(title)), body: child);
  Widget orders(String title, AdminFocus focus, {String? seller, String? status}) => framed(title,
    DashboardScreen(repository: widget.repository, capabilities: widget.capabilities,
      focus: focus, historyOnly: true, recordSellerType: seller, recordStatus: status));
  Widget register(String title, RecordKind kind) => framed(title,
    RecordRegisterScreen(repository: widget.repository, kind: kind));
  Widget movements(String title, String kind) => framed('دكان الحارة · $title', ListView(
    padding: const EdgeInsets.all(12), children: [GroceryWeeklyRegister(
      repository: widget.repository, refreshToken: kind, initialKind: kind)]));
  List<_RecordGroup> get groups => [
    _RecordGroup('points', 'متجر النقاط', Icons.stars_outlined, [
      if(AdminFeatureVisibility.pointsSettings && can(AdminCapability.points)) ...[
        _RecordLink('points_summary', 'ملخص إصدار واستبدال النقاط', 'الأرصدة والنقاط الصادرة والمصروفة', () => PointsOperationsScreen(repository: widget.repository, section: 'summary')),
        _RecordLink('points_sources', 'مصادر النقاط', 'توزيع النقاط حسب سبب الكسب', () => PointsOperationsScreen(repository: widget.repository, section: 'sources')),
        _RecordLink('points_funding', 'مساهمة الشركاء', 'المبيعات المؤهلة والمستحقات المرتبطة بالنقاط', () => PointsOperationsScreen(repository: widget.repository, section: 'funding')),
      ],
    ]),
    _RecordGroup('general', 'المتجر العام', Icons.storefront_outlined, [
      if(AdminFeatureVisibility.generalStore && can(AdminCapability.storeOperations)) ...[
        _RecordLink('general_orders', 'عمليات الشراء المكتملة', 'الطلبات التي تتضمن منتجات المتجر العام', () => orders('المتجر العام · المشتريات', AdminFocus.commerce, seller: 'general', status: 'completed')),
        _RecordLink('general_cancelled', 'الطلبات الملغاة والمستردة', 'الرجوع إلى الطلبات المغلقة', () => orders('المتجر العام · الإلغاء والاسترداد', AdminFocus.commerce, seller: 'general', status: 'cancelled')),
      ],
    ]),
    _RecordGroup('partners', 'الشركاء', Icons.handshake_outlined, [
      if(AdminFeatureVisibility.generalStore && can(AdminCapability.storeOperations)) ...[
        _RecordLink('partner_orders', 'طلبات منتجات الشركاء المكتملة', 'الطلبات التي تتضمن منتجًا من شريك', () => orders('الشركاء · طلبات المنتجات', AdminFocus.commerce, seller: 'partner', status: 'completed')),
        _RecordLink('partner_cancelled', 'الطلبات الملغاة والمستردة', 'طلبات الشركاء المغلقة بالإلغاء أو الاسترداد', () => orders('الشركاء · الإلغاء والاسترداد', AdminFocus.commerce, seller: 'partner', status: 'cancelled')),
      ],
      if(AdminFeatureVisibility.legacyRecords && can(AdminCapability.transactions)) _RecordLink('partner_purchases', 'عمليات الشراء المباشر والخصومات', 'العمليات المالية والتوفير المسجل', () => register('الشركاء · الشراء والخصومات', RecordKind.transactions)),
      if(AdminFeatureVisibility.legacyRecords && can(AdminCapability.partners)) _RecordLink('partner_activity', 'نشاط الشريك', 'اختر الشريك لمراجعة تغييراته المسجلة', () => framed('السجلات · اختر الشريك', LegacyPartnerRecordsPicker(repository: widget.repository))),
      if(AdminFeatureVisibility.legacyRecords && can(AdminCapability.storeCatalog)) _RecordLink('product_decisions', 'قرارات مراجعة المنتجات', 'قرارات النشر والرفض المسجلة', () => SourceRecordsScreen.productDecisions(widget.repository)),
    ]),
    if(AdminFeatureVisibility.grocery) _RecordGroup('grocery', 'دكان الحارة', Icons.local_grocery_store_outlined, [
      if(can(AdminCapability.groceryOperations)) _RecordLink('grocery_orders', 'طلبات الزبائن السابقة', 'التسليم والإلغاء وتفاصيل الطلب', () => orders('دكان الحارة · الطلبات السابقة', AdminFocus.grocery)),
      if(can(AdminCapability.groceryManagement)) ...[
        _RecordLink('grocery_all', 'الجرد وحركات المخزون', 'رصيد بداية ونهاية الأسبوع وجميع الحركات', () => movements('الجرد وحركات المخزون', 'all')),
        _RecordLink('grocery_receipt', 'إدخال واستلام البضاعة', 'حركات الكميات الواردة', () => movements('إدخال البضاعة', 'receipt')),
        _RecordLink('grocery_damage', 'التالف والهدر وانتهاء الصلاحية', 'الكميات المستبعدة وأسبابها', () => movements('التالف والهدر', 'damage')),
        _RecordLink('grocery_returns', 'المرتجعات للمصدر', 'الكميات المعادة', () => movements('المرتجعات', 'return')),
        _RecordLink('grocery_corrections', 'تصحيحات الكمية', 'الفروق والتصحيحات المسجلة', () => movements('تصحيحات الكمية', 'correction')),
      ],
    ]),
    _RecordGroup('rewards', 'المكافآت', Icons.redeem_outlined, [
      if(AdminFeatureVisibility.rewardedVideos && can(AdminCapability.ads)) _RecordLink('videos', 'شاهد واربح · سجل الفيديوهات', 'الدفع والتشغيل والمشاهدات والحالات السابقة', () => AdsAdminScreen(repository: widget.repository, role: widget.capabilities.role, rewardedOnly: true, historyOnly: true)),
      if(AdminFeatureVisibility.dailyRewards && can(AdminCapability.dailyRewards)) _RecordLink('daily_delivery', 'الجوائز اليومية · سجل التسليم', 'الفائزون وجهات الاستلام وحالات التسليم', () => DailyDeliveryAdminScreen(repository: widget.repository)),
      if(AdminFeatureVisibility.dailyRewards && can(AdminCapability.dailyRewards)) _RecordLink('scratch', 'امسح واربح · الحملات والتغييرات', 'الحملات السابقة وآخر التعديلات المسجلة', () => DailyRewardsAdminScreen(repository: widget.repository, historyOnly: true)),
      if(AdminFeatureVisibility.draws && can(AdminCapability.rewards)) _RecordLink('draws', 'السحوبات · السحوبات والنتائج', 'الجوائز والفائزون ونتائج السحب', () => RewardsAdminScreen(repository: widget.repository, historyOnly: true)),
    ]),
    _RecordGroup('membership', 'العضوية وخدمة العملاء', Icons.people_outline, [
      if(can(AdminCapability.membershipReview)) ...[
        _RecordLink('membership_renewals', 'طلبات التجديد المعتمدة والمرفوضة', 'القيمة والمدة وقرارات التجديد', () => const RenewalReviewScreen(historyOnly: true)),
      ],
      if(AdminFeatureVisibility.legacyRecords && can(AdminCapability.membersRead)) _RecordLink('member_transactions', 'عمليات عضو', 'ابحث عن العضو ثم راجع العمليات المسجلة في ملفه', () => framed('السجلات · اختر العضو', MembersScreen(repository: widget.repository, recordsOnly: true))),
      if(can(AdminCapability.supportOperations)) _RecordLink('support_closed', 'محادثات خدمة العملاء المغلقة', 'الرسائل السابقة وتفاصيل المتابعة', () => orders('خدمة العملاء · المحادثات المغلقة', AdminFocus.membershipSupport)),
      if(AdminFeatureVisibility.legacyRecords && can(AdminCapability.accountDeletions)) _RecordLink('account_deletions', 'طلبات حذف الحساب', 'طلبات الخصوصية وقراراتها', () => register('العضوية · طلبات حذف الحساب', RecordKind.deletions)),
    ]),
    _RecordGroup('administration', 'الإدارة والإعلانات', Icons.admin_panel_settings_outlined, [
      if(AdminFeatureVisibility.legacyRecords && can(AdminCapability.audit)) _RecordLink('audit', 'نشاط الإدارة', 'من نفّذ الإجراء ومتى وما الذي تغيّر', () => register('الإدارة · سجل النشاط', RecordKind.audit)),
      if(can(AdminCapability.notifications)) _RecordLink('notifications', 'سجل الإشعارات', 'الرسائل المرسلة إلى الأعضاء والشركاء وعدد من وصلت إليه', () => AdminNotificationsScreen(
        initialTab: AdminNotificationsTab.sent,
        canSend: true,
        canSwitchKinds: widget.capabilities.role == 'super_admin',
        onOpenNotice: (notice) => widget.onOpenDestination?.call(AdminRouteIntent.fromPayload(notice.tapPayload)),
      )),
      if(AdminFeatureVisibility.rewardedVideos && can(AdminCapability.ads)) _RecordLink('ads', 'سجل الحملات الإعلانية', 'الإعلانات والحملات العامة', () => AdsAdminScreen(repository: widget.repository, role: widget.capabilities.role, historyOnly: true)),
    ]),
  ].where((g) => g.links.isNotEmpty).toList();

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim();
    final visible = groups.map((g) => _RecordGroup(g.id, g.title, g.icon,
      g.links.where((l) => q.isEmpty || '${g.title} ${l.title} ${l.description}'.contains(q)).toList()))
      .where((g) => g.links.isNotEmpty).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
      const Text('السجلات', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AdminPalette.forest)),
      const SizedBox(height: 6),
      Text(RecordsHubStrings.intro, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 14),
      TextField(controller: search, onChanged: (_) => setState(() {}), decoration: InputDecoration(
        hintText: RecordsHubStrings.searchHint, prefixIcon: const Icon(Icons.search),
        suffixIcon: q.isEmpty ? null : IconButton(tooltip: 'مسح البحث', onPressed: () => setState(search.clear), icon: const Icon(Icons.close)))),
      const SizedBox(height: 12),
      if(visible.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('لا يوجد سجل مطابق. جرّب اسم القسم أو العملية.')),
      for(final group in visible) Card(margin: const EdgeInsets.only(bottom: 8), clipBehavior: Clip.antiAlias, child: ExpansionTile(
        key: ValueKey('${group.id}:${q.isNotEmpty}'), initiallyExpanded: q.isNotEmpty,
        leading: Icon(group.icon, color: AdminPalette.forest),
        title: Text(group.title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(RecordsHubStrings.count(group.links.length), style: Theme.of(context).textTheme.bodySmall),
        children: [for(final link in group.links) ListTile(
          key: ValueKey('record-${link.id}'), title: Text(link.title), subtitle: Text(link.description, style: Theme.of(context).textTheme.bodySmall),
          trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => link.build())),
        )],
      )),
    ]);
  }
}
class _RecordGroup {
  final String id, title;
  final IconData icon;
  final List<_RecordLink> links;
  const _RecordGroup(this.id, this.title, this.icon, this.links);
}
class _RecordLink {
  final String id, title, description;
  final Widget Function() build;
  const _RecordLink(this.id, this.title, this.description, this.build);
}
