import 'daily_delivery_admin_screen.dart';
import '../../core/utils/admin_numbers.dart';
import '../../widgets/admin_editor_scope.dart';
import '../../core/utils/admin_week.dart';
import '../../widgets/admin_weekly_records.dart';
import 'package:flutter/material.dart';

import '../../core/network/admin_api.dart';
import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';

class DailyRewardsAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool embedded;
  final bool historyOnly;

  const DailyRewardsAdminScreen({super.key, required this.repository, this.embedded=false, this.historyOnly=false});

  @override
  State<DailyRewardsAdminScreen> createState() => DailyRewardsAdminScreenState();
}

class DailyRewardsAdminScreenState extends State<DailyRewardsAdminScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic> data = const {};
  final Map<String, Map<String, dynamic>> _rewardUpdates = {};
  final List<Map<String, dynamic>> _rewardCreates = [];

  late final TabController _tabs;
  bool loading = true;
  bool savingProgram = false;
  bool publishing = false;
  bool campaignSaving = false;
  bool _publishNeedsReview = false;
  bool get mutationBusy => publishing || savingProgram || campaignSaving;
  String error = '';
  int _loadRevision=0;
  Future<void> refresh() async {if(!mutationBusy && !loading)await load();}

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this)..addListener(_onTabChanged);
    load();
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (mounted && !_tabs.indexIsChanging) setState(() {});
  }

  Future<void> load({bool keepDrafts = true}) async {
    if(!mounted)return;
    final revision=++_loadRevision;
    if (mounted) {
      setState(() {
        loading = true;
        error = '';
      });
    }
    try {
      final result = await widget.repository.dailyRewardsOverview();
      if(!mounted || revision!=_loadRevision)return;
      data=result;
      if (!keepDrafts) _clearDrafts(notify: false);
    } on AdminApiException catch (e) {
      if(mounted && revision==_loadRevision)error = adminErrorText(e);
    } catch (_) {
      if(mounted && revision==_loadRevision)error = 'تعذر تحميل امسح واربح.';
    } finally {
      if (mounted && revision==_loadRevision) setState(() => loading = false);
    }
  }

  Map<String, dynamic> get program =>
      Map<String, dynamic>.from(data['program'] as Map? ?? const {});
  Map<String, dynamic> get today =>
      Map<String, dynamic>.from(data['today'] as Map? ?? const {});
  Map<String, dynamic> get health =>
      Map<String, dynamic>.from(data['health'] as Map? ?? const {});

  List<Map<String, dynamic>> get campaigns =>
      (data['campaigns'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  List<Map<String, dynamic>> get activity =>
      (data['activity'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  Map<String, dynamic>? get defaultCampaign {
    for (final c in campaigns) {
      if ('${c['campaign_kind']}' == 'default') return c;
    }
    return null;
  }

  bool get hasDrafts => _rewardUpdates.isNotEmpty || _rewardCreates.isNotEmpty;

  List<Map<String, dynamic>> _itemsOf(Map<String, dynamic> campaign) {
    final result = (campaign['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .map((item) {
          final patch = _rewardUpdates['${item['id']}'];
          if (patch != null) item.addAll(patch);
          return item;
        })
        .toList();
    final campaignId = '${campaign['id']}';
    result.addAll(_rewardCreates.where((e) => '${e['campaign_id']}' == campaignId));
    return result;
  }

  DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse('$value')?.toLocal();
  }

  int _int(dynamic value, [int fallback = 0]) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? fallback;

  double _double(dynamic value, [double fallback = 0]) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? fallback;

  bool _isEvent(Map<String, dynamic> c) => '${c['campaign_kind']}' == 'event';

  bool _isCurrentEvent(Map<String, dynamic> c) {
    if (!_isEvent(c) || c['active'] != true) return false;
    final now = DateTime.now();
    final start = _date(c['starts_at']);
    final end = _date(c['ends_at']);
    return start != null && end != null && !now.isBefore(start) && now.isBefore(end);
  }

  bool _isPastEvent(Map<String, dynamic> c) {
    if (!_isEvent(c)) return false;
    final end = _date(c['ends_at']);
    return end != null && !end.isAfter(DateTime.now());
  }

  bool _isUpcomingEvent(Map<String, dynamic> c) {
    if (!_isEvent(c)) return false;
    final start = _date(c['starts_at']);
    return start != null && start.isAfter(DateTime.now());
  }

  List<Map<String, dynamic>> get currentEvents =>
      campaigns.where(_isCurrentEvent).toList();
  List<Map<String, dynamic>> get upcomingEvents =>
      campaigns.where(_isUpcomingEvent).toList()
        ..sort((a, b) => (_date(a['starts_at']) ?? DateTime(2100))
            .compareTo(_date(b['starts_at']) ?? DateTime(2100)));
  List<Map<String, dynamic>> get otherOpenEvents => campaigns
      .where((c) => _isEvent(c) && !_isCurrentEvent(c) && !_isUpcomingEvent(c) && !_isPastEvent(c))
      .toList();
  List<Map<String, dynamic>> get pastEvents => campaigns.where(_isPastEvent).toList()
    ..sort((a, b) => (_date(b['ends_at']) ?? DateTime(2000))
        .compareTo(_date(a['ends_at']) ?? DateTime(2000)));

  @override
  Widget build(BuildContext context) {
    if (widget.historyOnly) return Scaffold(
      appBar: AppBar(title: const Text('امسح واربح · الحملات السابقة والتغييرات'), actions: [
        IconButton(tooltip: 'تحديث', onPressed: loading ? null : refresh, icon: const Icon(Icons.refresh)),
      ]), body: loading ? const Center(child: CircularProgressIndicator()) : error.isNotEmpty ? _errorView() : _historyTab());
    final body=loading?const Center(child:CircularProgressIndicator()):error.isNotEmpty?_errorView():TabBarView(
      controller:_tabs,children:[_rewardsTab(),_campaignsTab()]);
    final tabs=SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),child:Row(children:[
      for(final e in const {0:'الجوائز اليومية',1:'الحملات'}.entries)
        Padding(padding:const EdgeInsetsDirectional.only(end:6),child:ChoiceChip(label:Text(e.value),selected:_tabs.index==e.key,
          onSelected:(_){_tabs.index=e.key;setState((){});})),
    ]));
    final workspace=Column(children:[
      TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DailyDeliveryAdminScreen(repository: widget.repository))), icon: const Icon(Icons.redeem), label: const Text('سجل تسليم الجوائز اليومية')),
      tabs,Expanded(child:body),if(hasDrafts)_draftBar()]);
    return widget.embedded?workspace:Scaffold(appBar:AppBar(title:const Text('امسح واربح'),actions:[
      IconButton(tooltip:'تحديث',onPressed:loading || publishing || savingProgram?null:refresh,icon:const Icon(Icons.refresh_rounded)),
    ]),body:workspace);
  }

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 44, color: AdminPalette.muted),
              const SizedBox(height: 12),
              Text(error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => load(),
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );

  Widget _rewardsTab() {
    final c = defaultCampaign;
    if (c == null) {
      return const Center(child: Text('الجوائز اليومية غير جاهزة بعد.'));
    }
    final items = _itemsOf(c);
    final fallback = items.where((e) => e['is_fallback'] == true && e['active'] == true).firstOrNull;
    final lowStock = items.where(_isLowStock).length;

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 110),
        children: [
          _statusCard(lowStock: lowStock),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('تحكم بالمكافأة اليومية', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              const SizedBox(height: 8),
              const Text('لتغيير الجائزة للجميع عدّل قيمة جوائز النقاط الحالية، بما فيها الاحتياطية. لتنويع النتائج أضف جوائز بقيم مختلفة وحدد فرصة الفوز لكل منها. كل عضو يحصل على نتيجة واحدة يوميًا، وقد تتكرر القيمة بين الأعضاء.'),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(onPressed: () => _editReward(c, null), icon: const Icon(Icons.add), label: const Text('إضافة قيمة نقاط أو جائزة')),
              const Text('التعديلات تُحفظ كمسودة حتى تضغط «اعتماد التغييرات».'),
            ],
          ))),
          const SizedBox(height: 12),
          _fallbackStrip(fallback),
          const SizedBox(height: 12),
          if (items.isEmpty)
            _emptyCard(
              icon: Icons.card_giftcard_outlined,
              title: 'ما في جوائز يومية',
              subtitle: 'أضف أول جائزة حتى يصبح النظام جاهزًا.',
              action: 'إضافة جائزة',
              onPressed: () => _editReward(c, null),
            )
          else
            ...items.map((r) => _rewardCard(c, r, items)),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: () => _editReward(c, null),
              icon: const Icon(Icons.add_rounded),
              label: const Text('إضافة جائزة'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusCard({required int lowStock}) {
    final enabled = program['enabled'] != false;
    final ready = health['default_campaign_ready'] == true && health['fallback_ready'] == true;
    final reserved = _int(today['reserved']);
    final current = currentEvents.isEmpty ? 'الجوائز اليومية' : '${currentEvents.first['name']}';
    final warning = !ready
        ? 'يلزم إصلاح الجائزة الاحتياطية قبل الاعتماد على النظام.'
        : lowStock > 0
            ? 'عندك $lowStock جائزة مخزونها منخفض.'
            : reserved > 0
                ? '$reserved جائزة بانتظار الكشف اليوم.'
                : 'النظام جاهز ويعمل بشكل طبيعي.';

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: enabled ? AdminPalette.greenSoft : AdminPalette.line,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    Icons.redeem_rounded,
                    color: enabled ? AdminPalette.emerald : AdminPalette.muted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'امسح واربح',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AdminPalette.forest),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        enabled ? (ready ? 'يعمل الآن' : 'مفعّل ويحتاج مراجعة') : 'متوقف مؤقتًا',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: enabled && ready ? AdminPalette.success : AdminPalette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(value: enabled, onChanged: mutationBusy ? null : _requestProgramToggle),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _metric('لعب اليوم', '${today['claims'] ?? 0}')),
                const SizedBox(width: 8),
                Expanded(child: _metric('تم الكشف', '${today['revealed'] ?? 0}')),
                const SizedBox(width: 8),
                Expanded(child: _metric('بانتظار الكشف', '${today['reserved'] ?? 0}')),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: ready && lowStock == 0 ? AdminPalette.greenSoft : AdminPalette.goldSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    ready && lowStock == 0 ? Icons.verified_rounded : Icons.warning_amber_rounded,
                    size: 19,
                    color: ready && lowStock == 0 ? AdminPalette.success : AdminPalette.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      warning,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'المصدر الحالي: $current',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AdminPalette.forest),
            ),
            const SizedBox(height: 4),
            const Text(
              'مرة يوميًا · البطاقة الأساسية فقط · التجديد 12:00 ليلًا بتوقيت بغداد',
              style: TextStyle(fontSize: 11.5, color: AdminPalette.muted, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AdminPalette.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AdminPalette.line),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AdminPalette.forest)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: AdminPalette.muted, fontWeight: FontWeight.w700)),
          ],
        ),
      );

  Widget _fallbackStrip(Map<String, dynamic>? fallback) {
    final ok = fallback != null;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: fallback == null || defaultCampaign == null
          ? null
          : () => _editReward(defaultCampaign!, fallback),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: ok ? AdminPalette.goldSoft : AdminPalette.dangerSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ok ? AdminPalette.gold.withValues(alpha: .45) : AdminPalette.danger.withValues(alpha: .25)),
        ),
        child: Row(
          children: [
            Icon(ok ? Icons.shield_rounded : Icons.error_outline_rounded, color: ok ? AdminPalette.warning : AdminPalette.danger),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ok ? 'الجائزة الاحتياطية: ${fallback['name']}' : 'لا توجد جائزة احتياطية',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AdminPalette.forest),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ok ? 'تضمن استمرار اللعب إذا نفدت بقية الجوائز.' : 'اختر جائزة نقاط غير محدودة قبل تشغيل النظام.',
                    style: const TextStyle(fontSize: 11.5, color: AdminPalette.muted),
                  ),
                ],
              ),
            ),
            if (ok) const Icon(Icons.chevron_right_rounded, color: AdminPalette.muted),
          ],
        ),
      ),
    );
  }

  Widget _rewardCard(
    Map<String, dynamic> campaign,
    Map<String, dynamic> reward,
    List<Map<String, dynamic>> all,
  ) {
    final active = reward['active'] == true;
    final fallback = reward['is_fallback'] == true;
    final unlimited = reward['unlimited'] == true;
    final quantity = _int(reward['quantity']);
    final allocated = _int(reward['allocated_count']);
    final remaining = unlimited ? null : (quantity - allocated).clamp(0, quantity);
    final dailyLimit = reward['daily_limit'] == null ? null : _int(reward['daily_limit']);
    final todayCount = _int(reward['today_claims']);
    final chance = _probability(reward, all);
    final low = _isLowStock(reward);
    final type = _rewardTypeLabel('${reward['reward_type']}');
    final subtitleParts = <String>[
      _chanceLabel(chance),
      unlimited ? 'غير محدودة' : 'متبقي $remaining',
      if (dailyLimit != null) 'حد يومي $dailyLimit',
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(AdminRadius.medium),
        onTap: () => _editReward(campaign, reward),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: AdminPalette.greenSoft, borderRadius: BorderRadius.circular(13)),
                child: Icon(
                  '${reward['reward_type']}' == 'points' ? Icons.stars_rounded : Icons.card_giftcard_rounded,
                  color: AdminPalette.emerald,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${reward['name']}',
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: AdminPalette.forest),
                          ),
                        ),
                        if (fallback) ...[
                          const SizedBox(width: 6),
                          _pill('احتياطية', AdminPalette.warning),
                        ],
                        if (low) ...[
                          const SizedBox(width: 6),
                          _pill('مخزون منخفض', AdminPalette.danger),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_rewardValueLabel(reward)} · $type',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AdminPalette.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitleParts.join(' · '),
                      style: const TextStyle(fontSize: 11.5, color: AdminPalette.muted, height: 1.35),
                    ),
                    if (dailyLimit != null && todayCount >= dailyLimit) ...[
                      const SizedBox(height: 4),
                      const Text('وصلت للحد اليومي', style: TextStyle(fontSize: 11, color: AdminPalette.warning, fontWeight: FontWeight.w800)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: active,
                onChanged: fallback ? null : (v) => _stageRewardToggle(reward, v),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _probability(Map<String, dynamic> reward, List<Map<String, dynamic>> all) {
    bool eligible(Map<String, dynamic> r) {
      if (r['active'] != true) return false;
      if (r['unlimited'] != true && _int(r['allocated_count']) >= _int(r['quantity'])) return false;
      final limit = r['daily_limit'] == null ? null : _int(r['daily_limit']);
      if (limit != null && _int(r['today_claims']) >= limit) return false;
      return _double(r['weight']) > 0;
    }

    if (!eligible(reward)) return 0;
    final total = all.where(eligible).fold<double>(0, (sum, r) => sum + _double(r['weight']));
    return total <= 0 ? 0 : (_double(reward['weight']) / total) * 100;
  }

  String _chanceLabel(double value) {
    final rounded = value.round();
    final level = value < 10 ? 'منخفضة' : value < 35 ? 'متوسطة' : 'مرتفعة';
    return 'فرصة $level · تقريبًا $rounded%';
  }

  bool _isLowStock(Map<String, dynamic> r) {
    if (r['active'] != true || r['unlimited'] == true) return false;
    final q = _int(r['quantity']);
    if (q <= 0) return true;
    final left = (q - _int(r['allocated_count'])).clamp(0, q);
    return left <= 5 || left / q <= .10;
  }

  String _rewardTypeLabel(String type) => switch (type) {
        'points' => 'نقاط',
        'gift' => 'منتج من المتجر العام',
        'coupon' => 'قسيمة شرائية',
        'no_win' => 'حظ أوفر',
        'draw_entry' => 'دخول سحب',
        _ => 'جائزة',
      };

  String _rewardValueLabel(Map<String, dynamic> r) {
    if ('${r['reward_type']}' == 'points') return '${_int(r['points_value'])} نقطة';
    return '${r['name']}';
  }

  Widget _campaignsTab() {
    final visible = <Map<String, dynamic>>[
      ...currentEvents,
      ...upcomingEvents,
      ...otherOpenEvents,
    ];
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 110),
        children: [
          _sectionHeading('الحملة الحالية', 'الحملة الخاصة تتقدم على الجوائز اليومية فقط ضمن وقتها.'),
          if (currentEvents.isEmpty)
            _compactInfo(Icons.event_available_rounded, 'لا توجد حملة خاصة الآن', 'الجوائز اليومية هي التي تعمل حاليًا.')
          else
            ...currentEvents.map(_campaignCard),
          const SizedBox(height: 18),
          _sectionHeading('الحملات القادمة', 'جهزها مسبقًا، وستبدأ تلقائيًا إذا كانت مفعلة.'),
          if (visible.where((e) => !_isCurrentEvent(e)).isEmpty)
            _compactInfo(Icons.calendar_month_outlined, 'ما في حملات قادمة', 'أنشئ حملة للعيد أو رمضان أو أي مناسبة خاصة.')
          else
            ...visible.where((e) => !_isCurrentEvent(e)).map(_campaignCard),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _createCampaign,
            icon: const Icon(Icons.add_rounded),
            label: const Text('حملة جديدة'),
          ),
        ],
      ),
    );
  }

  Widget _campaignCard(Map<String, dynamic> c) {
    final active = c['active'] == true;
    final current = _isCurrentEvent(c);
    final upcoming = _isUpcomingEvent(c);
    final stats = Map<String, dynamic>.from(c['stats'] as Map? ?? const {});
    final items = _itemsOf(c);
    final start = _date(c['starts_at']);
    final end = _date(c['ends_at']);
    final status = current
        ? 'تعمل الآن'
        : upcoming
            ? (active ? 'مجدولة' : 'غير مفعلة')
            : (active ? 'مفعلة' : 'متوقفة');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                          Flexible(child: Text('${c['name']}', style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: AdminPalette.forest))),
                          const SizedBox(width: 7),
                          _pill(status, current ? AdminPalette.success : active ? AdminPalette.info : AdminPalette.muted),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${_shortDate(start)} → ${_shortDate(end)} · ${items.length} جائزة',
                        style: const TextStyle(fontSize: 11.5, color: AdminPalette.muted, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                Switch(value: active, onChanged: (v) => _requestCampaignToggle(c, v)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _miniStat('مشاركات', '${stats['claims'] ?? 0}'),
                _miniStat('مكشوف', '${stats['revealed'] ?? 0}'),
                if (_int(stats['reserved']) > 0) _miniStat('معلق', '${stats['reserved'] ?? 0}'),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => _editCampaign(c),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('تعديل'),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: () => _openCampaignRewards(c),
                  icon: const Icon(Icons.card_giftcard_outlined, size: 18),
                  label: const Text('الجوائز'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyTab() {
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 36),
        children: [
          _sectionHeading('الحملات السابقة', 'تبقى محفوظة للرجوع إلى نتائجها بدون أن تزحم شاشة التشغيل.'),
          if (pastEvents.isEmpty)
            _compactInfo(Icons.history_rounded, 'لا يوجد سجل حملات بعد', 'الحملات المنتهية ستظهر هنا تلقائيًا.')
          else
            AdminWeeklyRecords(rows: pastEvents, storageKey: 'daily-campaign-history', dateFields: const ['ends_at', 'created_at'], recordBuilder: _pastCampaignRow),
          const SizedBox(height: 20),
          _sectionHeading('آخر التغييرات', 'سجل مبسط لما تم تعديله في نظام امسح واربح.'),
          if (activity.isEmpty)
            _compactInfo(Icons.receipt_long_outlined, 'لا توجد تغييرات مسجلة', 'أي تعديل إداري جديد سيظهر هنا.')
          else
            AdminWeeklyRecords(rows: activity, storageKey: 'daily-activity', recordBuilder: _activityRow),
        ],
      ),
    );
  }

  Widget _pastCampaignRow(Map<String, dynamic> c) {
    final stats = Map<String, dynamic>.from(c['stats'] as Map? ?? const {});
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AdminPalette.canvas,
          child: Icon(Icons.history_rounded, color: AdminPalette.muted),
        ),
        title: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text('${_shortDate(_date(c['starts_at']))} → ${_shortDate(_date(c['ends_at']))} · ${stats['claims'] ?? 0} مشاركة · ${stats['revealed'] ?? 0} مكشوف'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _showPastCampaign(c),
      ),
    );
  }

  Widget _activityRow(Map<String, dynamic> row) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 2),
      leading: const Icon(Icons.circle, size: 9, color: AdminPalette.emerald),
      title: Text(_activityLabel('${row['action']}'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
      subtitle: Text(_dateTimeLabel(AdminWeek.localDateTime(row['created_at'])), style: const TextStyle(fontSize: 11, color: AdminPalette.muted)),
    );
  }

  String _activityLabel(String action) => switch (action) {
        'daily_rewards.program.toggled' => 'تم تغيير حالة تشغيل النظام',
        'daily_rewards.campaign.created' => 'تم إنشاء حملة جديدة',
        'daily_rewards.campaign.updated' => 'تم تعديل حملة',
        'daily_rewards.campaign.toggled' => 'تم تغيير حالة حملة',
        'daily_rewards.item.created' => 'تمت إضافة جائزة',
        'daily_rewards.item.updated' => 'تم تعديل جائزة',
        'daily_rewards.item.toggled' => 'تم تغيير حالة جائزة',
        'daily_rewards.fallback.changed' => 'تم تغيير الجائزة الاحتياطية',
        _ => 'تم تحديث إعدادات امسح واربح',
      };

  Widget _sectionHeading(String title, String subtitle) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AdminPalette.forest)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AdminPalette.muted, height: 1.35)),
          ],
        ),
      );

  Widget _compactInfo(IconData icon, String title, String subtitle) => Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: AdminPalette.emerald),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AdminPalette.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _emptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String action,
    required VoidCallback onPressed,
  }) => Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Icon(icon, size: 38, color: AdminPalette.muted),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AdminPalette.muted)),
              const SizedBox(height: 12),
              FilledButton(onPressed: onPressed, child: Text(action)),
            ],
          ),
        ),
      );

  Widget _miniStat(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(color: AdminPalette.canvas, borderRadius: BorderRadius.circular(10)),
        child: Text('$label $value', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AdminPalette.muted)),
      );

  Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: .11), borderRadius: BorderRadius.circular(AdminRadius.pill)),
        child: Text(text, style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.w900)),
      );

  String _shortDate(DateTime? value) {
    if (value == null) return '—';
    return '${value.day}/${value.month}/${value.year}';
  }

  String _dateTimeLabel(DateTime? value) {
    if (value == null) return '—';
    final h = value.hour.toString().padLeft(2, '0');
    final m = value.minute.toString().padLeft(2, '0');
    return '${_shortDate(value)} · $h:$m';
  }

  Widget _draftBar()=>SafeArea(top:false,child:Container(
    padding:const EdgeInsets.all(12),color:AdminPalette.surface,
    child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('عندك تغييرات غير معتمدة',style:TextStyle(fontWeight:FontWeight.w800,color:AdminPalette.forest)),
      Text(_publishNeedsReview
        ? 'انقطع تأكيد إنشاء جائزة وقد تكون حُفظت. راجع الجوائز بعد التحديث، ثم ألغِ المسودات وأضف فقط ما لم يُحفظ لمنع التكرار.'
        : 'لن تظهر للمستخدمين قبل الاعتماد.'),
      Wrap(alignment:WrapAlignment.end,spacing:8,children:[
        TextButton(onPressed:mutationBusy || loading || error.isNotEmpty?null:()=>_clearDrafts(),child:const Text('إلغاء')),
        FilledButton(onPressed:mutationBusy || loading || error.isNotEmpty || _publishNeedsReview?null:_previewAndPublish,child:Text(publishing?'جارٍ الاعتماد…':'اعتماد التغييرات')),
      ]),
    ])));

  void _clearDrafts({bool notify = true}) {
    _publishNeedsReview = false;
    _rewardUpdates.clear();
    _rewardCreates.clear();
    if (notify && mounted) setState(() {});
  }

  void _stageRewardToggle(Map<String, dynamic> reward, bool active) {
    if (mutationBusy || loading || !mounted) return;
    final id = '${reward['id']}';
    if (id.startsWith('local_')) {
      final index = _rewardCreates.indexWhere((e) => '${e['id']}' == id);
      if (index >= 0) _rewardCreates[index] = {..._rewardCreates[index], 'active': active};
    } else {
      _rewardUpdates[id] = {...?_rewardUpdates[id], 'active': active};
    }
    setState(() {});
  }

  Future<void> _previewAndPublish() async {
    if (!hasDrafts || mutationBusy || loading || error.isNotEmpty || _publishNeedsReview) return;
    final updateCount = _rewardUpdates.length;
    final createCount = _rewardCreates.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اعتماد التغييرات؟'),
        content: Text(
          'سيتم تطبيق ${updateCount + createCount} تغيير الآن.'
          '${createCount > 0 ? '\n• إضافة $createCount جائزة' : ''}'
          '${updateCount > 0 ? '\n• تعديل $updateCount جائزة' : ''}'
          '\n\nيتحقق الخادم من صلاحية الجوائز عند الحفظ.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('رجوع')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('اعتماد الآن')),
        ],
      ),
    );
    if (ok != true || !mounted || mutationBusy || loading) return;

    setState(() => publishing = true);
    try {
      final normalChanges = <MapEntry<String, Map<String, dynamic>>>[];
      final fallbackOnChanges = <MapEntry<String, Map<String, dynamic>>>[];
      final fallbackOffChanges = <MapEntry<String, Map<String, dynamic>>>[];
      for (final entry in _rewardUpdates.entries) {
        if (entry.value['is_fallback'] == true) {
          fallbackOnChanges.add(entry);
        } else if (_serverReward(entry.key)?['is_fallback'] == true) {
          fallbackOffChanges.add(entry);
        } else {
          normalChanges.add(entry);
        }
      }

      final normalCreates = _rewardCreates.where((e) => e['is_fallback'] != true).toList();
      final fallbackCreates = _rewardCreates.where((e) => e['is_fallback'] == true).toList();

      for (final entry in normalChanges) {
        final original = _serverReward(entry.key);
        if (original == null) throw const AdminApiException('REWARD_NOT_FOUND');
        await _sendRewardUpdate({...original, ...entry.value});
        _rewardUpdates.remove(entry.key);
      }

      for (final reward in normalCreates) {
        await _sendRewardCreate(reward);
        _rewardCreates.removeWhere((draft) => draft['id'] == reward['id']);
      }

      // Save the replacement fallback before clearing the previous one.
      for (final reward in fallbackCreates) {
        await _sendRewardCreate(reward);
        _rewardCreates.removeWhere((draft) => draft['id'] == reward['id']);
      }
      for (final entry in fallbackOnChanges) {
        final original = _serverReward(entry.key);
        if (original == null) throw const AdminApiException('REWARD_NOT_FOUND');
        await _sendRewardUpdate({...original, ...entry.value});
        _rewardUpdates.remove(entry.key);
      }
      for (final entry in fallbackOffChanges) {
        final original = _serverReward(entry.key);
        if (original == null) throw const AdminApiException('REWARD_NOT_FOUND');
        await _sendRewardUpdate({...original, ...entry.value});
        _rewardUpdates.remove(entry.key);
      }

      _clearDrafts(notify: false);
      await load(keepDrafts: false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم اعتماد التغييرات بنجاح.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث البيانات وتحقق من النتيجة قبل إعادة المحاولة.')));
      await load();
    } finally {
      if (mounted) setState(() => publishing = false);
    }
  }

  Map<String, dynamic>? _serverReward(String id) {
    for (final c in campaigns) {
      for (final raw in (c['items'] as List? ?? const [])) {
        if (raw is Map && '${raw['id']}' == id) return Map<String, dynamic>.from(raw);
      }
    }
    return null;
  }

  Future<void> _sendRewardUpdate(Map<String, dynamic> r) => widget.repository.updateDailyRewardItem(
        id: '${r['id']}',
        name: '${r['name']}'.trim(),
        rewardType: '${r['reward_type']}',
        pointsValue: _int(r['points_value']),
        quantity: _int(r['quantity'], 1),
        weight: _double(r['weight'], 1),
        rarity: '${r['rarity']}',
        active: r['active'] == true,
        unlimited: r['unlimited'] == true,
        dailyLimit: r['daily_limit'] == null ? null : _int(r['daily_limit']),
        isFallback: r['is_fallback'] == true,
        imageUrl: '${r['image_url'] ?? ''}',
        description: '${r['description'] ?? ''}',
        productId: r['product_id'] as String?,
        voucherValueSyp: r['voucher_value_syp'] == null ? null : _int(r['voucher_value_syp']),
        pickupPartnerId: r['pickup_partner_id'] as String?,
        pickupAddress: r['pickup_address'] as String?,
        pickupDays: _int(r['pickup_days'],30),
      );

  Future<void> _sendRewardCreate(Map<String, dynamic> reward) async {
    try {
      await widget.repository.createDailyRewardItem(
        campaignId: '${reward['campaign_id']}',
        active: reward['active'] == true,
        name: '${reward['name']}'.trim(),
        rewardType: '${reward['reward_type']}',
        pointsValue: _int(reward['points_value']),
        quantity: _int(reward['quantity'], 1),
        weight: _double(reward['weight'], 1),
        rarity: '${reward['rarity']}',
        unlimited: reward['unlimited'] == true,
        dailyLimit: reward['daily_limit'] == null ? null : _int(reward['daily_limit']),
        isFallback: reward['is_fallback'] == true,
        imageUrl: '${reward['image_url'] ?? ''}',
        description: '${reward['description'] ?? ''}',
        productId: reward['product_id'] as String?,
        voucherValueSyp: reward['voucher_value_syp'] == null ? null : _int(reward['voucher_value_syp']),
        pickupPartnerId: reward['pickup_partner_id'] as String?,
        pickupAddress: reward['pickup_address'] as String?,
        pickupDays: _int(reward['pickup_days'],30),
      );
    } catch (e) {
      if (e is! AdminApiException || e.status == null || e.status! >= 500) {
        _publishNeedsReview = true;
      }
      rethrow;
    }
  }

  Future<void> _requestProgramToggle(bool enabled) async {
    if (mutationBusy || loading) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(enabled ? 'تشغيل امسح واربح؟' : 'إيقاف امسح واربح مؤقتًا؟'),
        content: Text(
          enabled
              ? 'سيعود النظام للعمل فورًا حسب الجوائز والحملات الحالية.'
              : 'لن يحصل الأعضاء على جائزة يومية حتى تعيد تشغيله. السجل والجوائز لن تُحذف.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(enabled ? 'تشغيل' : 'إيقاف مؤقت')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _setProgram(enabled);
  }

  Future<void> _setProgram(bool enabled) async {
    if (!mounted || mutationBusy || loading) return;
    setState(() => savingProgram = true);
    try {
      await widget.repository.setDailyRewardsProgramEnabled(enabled);
      await load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث البيانات وتحقق من النتيجة قبل إعادة المحاولة.')));
    } finally {
      if (mounted) setState(() => savingProgram = false);
    }
  }

  Future<void> _requestCampaignToggle(Map<String, dynamic> c, bool active) async {
    if (mutationBusy || loading) return;
    if (active && (_rewardCreates.any((r) => r['campaign_id'] == c['id']) ||
        _rewardUpdates.keys.any((id) => _serverReward(id)?['campaign_id'] == c['id']))) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اعتمد تعديلات جوائز الحملة أولًا ثم شغّلها.')));
      return;
    }
    if (active && _itemsOf(c).where((r) => r['active'] == true).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أضف جائزة مفعلة واحدة على الأقل قبل تشغيل الحملة.')));
      return;
    }
    final now = DateTime.now();
    final start = _date(c['starts_at']);
    final end = _date(c['ends_at']);
    final affectsNow = active && start != null && end != null && !now.isBefore(start) && now.isBefore(end);
    if (affectsNow) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تشغيل الحملة الآن؟'),
          content: Text('ستصبح «${c['name']}» مصدر الجوائز بدل الجوائز اليومية حتى نهاية مدتها.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('رجوع')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تشغيل الآن')),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!mounted || mutationBusy || loading) return;
    setState(() => campaignSaving = true);
    try {
      await widget.repository.toggleDailyRewardCampaign('${c['id']}', active);
      await load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث البيانات وتحقق من النتيجة قبل إعادة المحاولة.')));
    } finally {
      if (mounted) setState(() => campaignSaving = false);
    }
  }

  Future<void> _createCampaign() async {
    if (mutationBusy || loading) return;
    final result = await _campaignEditor(null);
    if (result == null || !mounted) return;
    if (!mounted || mutationBusy || loading) return;
    setState(() => campaignSaving = true);
    try {
      await widget.repository.createDailyRewardCampaign(
        name: '${result['name']}',
        startsAt: result['starts_at'] as DateTime,
        endsAt: result['ends_at'] as DateTime,
        priority: _int(result['priority'], 10),
        active: result['active'] == true,
      );
      await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إنشاء الحملة. أضف جوائزها قبل موعد البداية.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث البيانات وتحقق من النتيجة قبل إعادة المحاولة.')));
    } finally {
      if (mounted) setState(() => campaignSaving = false);
    }
  }

  Future<void> _editCampaign(Map<String, dynamic> c) async {
    if (mutationBusy || loading) return;
    final result = await _campaignEditor(c);
    if (result == null || !mounted) return;
    if (!mounted || mutationBusy || loading) return;
    setState(() => campaignSaving = true);
    try {
      await widget.repository.updateDailyRewardCampaign(
        id: '${c['id']}',
        name: '${result['name']}',
        startsAt: result['starts_at'] as DateTime,
        endsAt: result['ends_at'] as DateTime,
        priority: _int(result['priority'], 10),
      );
      if (c['active'] != result['active']) {
        await widget.repository.toggleDailyRewardCampaign('${c['id']}', result['active'] == true);
      }
      await load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث البيانات وتحقق من النتيجة قبل إعادة المحاولة.')));
    } finally {
      if (mounted) setState(() => campaignSaving = false);
    }
  }

  Future<Map<String, dynamic>?> _campaignEditor(Map<String, dynamic>? existing) async {
    final editing = existing != null;
    final name = TextEditingController(text: editing ? '${existing['name']}' : 'حملة مناسبة');
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    DateTime start = _date(existing?['starts_at']) ?? tomorrow;
    DateTime end = _date(existing?['ends_at']) ?? start.add(const Duration(days: 7)).subtract(const Duration(seconds: 1));
    bool active = editing ? existing['active'] == true : false;
    final priority = TextEditingController(text: editing ? '${existing['priority'] ?? 10}' : '10');
    bool advanced = false;

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => AdminEditorScope(
        controllers: [name, priority],
        child: StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(editing ? 'تعديل الحملة' : 'حملة جديدة', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الحملة')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _dateButton('تبدأ', start, () async {
                      final picked = await showDatePicker(context: ctx, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 3650)), initialDate: start);
                      if (picked != null) setLocal(() => start = DateTime(picked.year, picked.month, picked.day));
                    })),
                    const SizedBox(width: 8),
                    Expanded(child: _dateButton('تنتهي', end, () async {
                      final picked = await showDatePicker(context: ctx, firstDate: start, lastDate: DateTime.now().add(const Duration(days: 3650)), initialDate: end.isBefore(start) ? start : end);
                      if (picked != null) setLocal(() => end = DateTime(picked.year, picked.month, picked.day, 23, 59, 59));
                    })),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('مفعلة'),
                  subtitle: const Text('إذا كانت بدايتها بالمستقبل ستبدأ تلقائيًا بموعدها.'),
                  value: active,
                  onChanged: (v) => setLocal(() => active = v),
                ),
                TextButton.icon(
                  onPressed: () => setLocal(() => advanced = !advanced),
                  icon: Icon(advanced ? Icons.expand_less : Icons.tune_rounded),
                  label: Text(advanced ? 'إخفاء الإعدادات المتقدمة' : 'إعدادات متقدمة'),
                ),
                if (advanced) ...[
                  const SizedBox(height: 4),
                  TextField(controller: priority, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'أولوية الحملة')),
                  const SizedBox(height: 5),
                  const Text('الأولوية تستخدم فقط إذا تداخلت حملتان بنفس الوقت. الرقم الأعلى يتقدم.', style: TextStyle(fontSize: 11, color: AdminPalette.muted)),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () {
                    final title = name.text.trim();
                    if (title.isEmpty || !end.isAfter(start)) return;
                    Navigator.pop(ctx, {
                      'name': title,
                      'starts_at': start,
                      'ends_at': end,
                      'priority': parseAdminWholeNumber(priority.text) ?? 10,
                      'active': active,
                    });
                  },
                  child: Text(editing ? 'حفظ التعديل' : 'إنشاء الحملة'),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );

    return result;
  }

  Widget _dateButton(String label, DateTime value, VoidCallback onTap) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 10.5, color: AdminPalette.muted)),
            const SizedBox(height: 2),
            Text(_shortDate(value), style: const TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Future<void> _openCampaignRewards(Map<String, dynamic> campaign) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final items = _itemsOf(campaign);
        return StatefulBuilder(
          builder: (ctx, setLocal) => Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('جوائز ${campaign['name']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                  ],
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .52),
                  child: items.isEmpty
                      ? const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد جوائز في هذه الحملة بعد.')))
                      : ListView(
                          shrinkWrap: true,
                          children: items.map((r) => ListTile(
                            title: Text('${r['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text('${_rewardValueLabel(r)} · ${r['active'] == true ? 'مفعلة' : 'متوقفة'}'),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () async {
                              Navigator.pop(ctx);
                              await _editReward(campaign, r);
                            },
                          )).toList(),
                        ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _editReward(campaign, null);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة جائزة للحملة'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editReward(Map<String, dynamic> campaign, Map<String, dynamic>? existing) async {
    if (mutationBusy || loading) return;
    final editing = existing != null;
    final current = editing ? {...existing} : <String, dynamic>{};
    List<Map<String, dynamic>> products = [];
    try {
      final catalog = await widget.repository.dailyPrizeProducts();
      products = (catalog['products'] as List? ?? []).whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) { /* Points and vouchers remain usable without the catalog. */ }
    if (!mounted || mutationBusy || loading) return;
    final pickupAddress = TextEditingController(text: '${current['pickup_address'] ?? ''}');
    final pickupDays = TextEditingController(text: '${current['pickup_days'] ?? 30}');
    final points = TextEditingController(text: '${current['points_value'] ?? 10}');
    final qty = TextEditingController(text: '${current['quantity'] ?? 1}');
    final voucher = TextEditingController(text: '${current['voucher_value_syp'] ?? ''}');
    final limit = TextEditingController(text: '${current['daily_limit'] ?? ''}');
    String type = '${current['reward_type'] ?? 'points'}';
    String? productId = current['product_id'] as String?;
    if (productId != null && !products.any((p) => p['id'] == productId)) {
      products.add({'id': productId, 'name': '${current['name']} (غير متاح حاليًا)', 'stock_qty': 0});
    }
    double weight = _double(current['weight'], 8);
    String chance = _chancePreset(weight);
    bool unlimited = current['unlimited'] == true;
    bool fallback = current['is_fallback'] == true;
    final protectedCurrentFallback = fallback;
    final isDefault = '${campaign['campaign_kind']}' == 'default';
    String validationError = '';
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (ctx) => AdminEditorScope(controllers: [points, qty, voucher, limit, pickupAddress, pickupDays],
        child: StatefulBuilder(builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(editing ? 'تعديل الجائزة' : 'إضافة جائزة', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: type, isExpanded: true,
                decoration: const InputDecoration(labelText: 'ماذا سيظهر للزبون؟'),
                items: [
                  const DropdownMenuItem(value: 'points', child: Text('نقاط')),
                  const DropdownMenuItem(value: 'gift', child: Text('منتج من المتجر العام')),
                  const DropdownMenuItem(value: 'coupon', child: Text('قسيمة شرائية')),
                  const DropdownMenuItem(value: 'no_win', child: Text('حظ أوفر، حاول المرة القادمة')),
                  if (type == 'draw_entry') const DropdownMenuItem(value: 'draw_entry', child: Text('دخول سحب — جائزة سابقة')),
                ],
                onChanged: protectedCurrentFallback ? null : (v) => setLocal(() {
                  type = v ?? 'points';
                  unlimited = type == 'no_win';
                  fallback = false;
                }),
              ),
              const SizedBox(height: 12),
              if (type == 'points') TextField(controller: points, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'عدد النقاط التي يفوز بها الزبون')),
              if (type == 'gift') ...[
                DropdownButtonFormField<String>(
                  initialValue: productId, isExpanded: true,
                  decoration: const InputDecoration(labelText: 'اختر المنتج'),
                  items: products.map((p) => DropdownMenuItem(value: '${p['id']}',
                    child: Text('${p['name']}', maxLines: 1, overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (v) => setLocal(() => productId = v),
                ),
                const SizedBox(height: 6),
                Text(products.isEmpty ? 'تعذر جلب منتجات متاحة. أغلق البطاقة وافتحها لإعادة المحاولة.'
                    : 'خصص كمية لهذه الجوائز قبل النشر. تسليم المنتج برمز الجائزة؛ اختيار المنتج هنا لا يحجز مخزون المتجر.'),
              ],
              if (type == 'coupon') ...[
                TextField(controller: voucher, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'قيمة القسيمة بالليرة السورية الجديدة', hintText: 'مثلًا: 500')),
                const Text('قسيمة تُسلّم من إدارة جوفاكس برمز الجائزة؛ ليست رصيد نقاط ولا خصمًا تلقائياً عند الدفع.'),
              ],
              if (type == 'gift' || type == 'coupon') ...[
                const Text('تسليم الجوائز من إدارة جوفاكس حصراً'),
                TextField(controller: pickupAddress, decoration: const InputDecoration(labelText: 'عنوان الاستلام بالتفصيل')),
                TextField(controller: pickupDays, inputFormatters: const [AdminDigitsInputFormatter()], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مهلة الاستلام بالأيام (1–365)', helperText: 'تبدأ بعد كشف الجائزة. التعديل يطبق على الجوائز القادمة فقط.')),
              ],
              if (type == 'no_win') const Text('تستهلك محاولة اليوم دون إضافة نقاط أو إصدار منتج أو قسيمة. تظهر عبارة: حظ أوفر، حاول المرة القادمة.'),
              if (type != 'no_win') ...[
                const SizedBox(height: 12),
                if (type == 'points') SwitchListTile(
                  contentPadding: EdgeInsets.zero, title: const Text('عدد جوائز غير محدود'),
                  value: unlimited, onChanged: fallback ? null : (v) => setLocal(() => unlimited = v)),
                if (!unlimited) TextField(controller: qty, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'عدد الجوائز المتاحة', helperText: 'إجمالي الجوائز؛ يتوقف الفوز بها عند نفاد العدد')),
                const SizedBox(height: 10),
                TextField(controller: limit, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'أقصى عدد فائزين يوميًا (اختياري)')),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: chance, decoration: const InputDecoration(labelText: 'فرصة ظهور هذه النتيجة', helperText: 'نسبية بين النتائج المتاحة؛ ليست نسبة مئوية ثابتة'),
                items: const [DropdownMenuItem(value: 'low', child: Text('قليلة')),
                  DropdownMenuItem(value: 'medium', child: Text('متوسطة')),
                  DropdownMenuItem(value: 'high', child: Text('كثيرة'))],
                onChanged: (v) => setLocal(() { chance = v ?? 'medium'; weight = switch(chance) {'low' => 2, 'high' => 20, _ => 8}; }),
              ),
              if (isDefault && type == 'points') SwitchListTile(
                contentPadding: EdgeInsets.zero, title: const Text('استخدامها كجائزة احتياطية'),
                subtitle: const Text('نقاط غير محدودة تضمن استمرار المحاولة عند نفاد بقية الجوائز.'),
                value: fallback, onChanged: protectedCurrentFallback ? null : (v) => setLocal(() { fallback=v; if(v)unlimited=true; })),
              if (validationError.isNotEmpty) Text(validationError, style: const TextStyle(color: AdminPalette.danger)),
              const SizedBox(height: 14),
              FilledButton(onPressed: () {
                final pv = type == 'points' ? parseAdminWholeNumber(points.text) ?? 0 : 0;
                final vv = type == 'coupon' ? parseAdminWholeNumber(voucher.text) : null;
                final q = parseAdminWholeNumber(qty.text) ?? 0;
                final dl = type == 'no_win' || limit.text.trim().isEmpty ? null : parseAdminWholeNumber(limit.text) ?? 0;
                final product = products.where((p) => p['id'] == productId).firstOrNull;
                if ((type == 'points' && pv <= 0) || (type == 'coupon' && (vv == null || vv <= 0)) ||
                    (type == 'gift' && (product == null || q > _int(product['stock_qty']))) ||
                    (type != 'no_win' && !unlimited && q <= 0) || (dl != null && dl <= 0)) {
                  setLocal(() => validationError = 'تحقق من القيمة والعدد، واختر منتجًا متوفرًا بكمية تكفي الجوائز.');return;
                }
                if (['gift','coupon'].contains(type) && (pickupAddress.text.trim().length < 3 || pickupAddress.text.trim().length > 500 || (int.tryParse(pickupDays.text) ?? 0) < 1 || (int.tryParse(pickupDays.text) ?? 0) > 365)) {
                  setLocal(() => validationError = 'حدد الشريك وعنوان الاستلام ومهلة من 1 إلى 365 يوماً.'); return;
                }
                final name = switch(type) {
                  'points' => '$pv نقطة', 'gift' => '${product!['name']}',
                  'coupon' => 'قسيمة شراء بقيمة $vv ل.س جديدة',
                  'no_win' => 'حظ أوفر، حاول المرة القادمة', _ => '${current['name']}',
                };
                Navigator.pop(ctx, {
                  ...current,
                  'id': editing ? '${current['id']}' : 'local_${DateTime.now().microsecondsSinceEpoch}',
                  'campaign_id': '${campaign['id']}', 'name': name, 'reward_type': type,
                  'points_value': pv, 'product_id': type == 'gift' ? productId : null,
                  'pickup_address': pickupAddress.text.trim(), 'pickup_days': int.tryParse(pickupDays.text) ?? 30,
                  'voucher_value_syp': vv, 'quantity': type == 'no_win' || unlimited ? 1 : q,
                  'allocated_count': _int(current['allocated_count']), 'weight': weight,
                  'rarity': '${current['rarity'] ?? 'common'}', 'unlimited': type == 'no_win' || unlimited,
                  'daily_limit': dl, 'is_fallback': fallback, 'active': fallback || current['active'] != false,
                  'description': switch(type) {
                    'no_win' => 'لم تربح هذه المرة. عد للمحاولة في اليوم التالي.',
                    'gift' => 'افتح جوائزي اليومية لعرض جهة الاستلام ورمز الجائزة.',
                    'coupon' => 'قسيمة شراء بقيمة $vv ل.س جديدة من JOVX. افتح جوائزي اليومية لاستلامها من الشريك المحدد.',
                    _ => '${current['description'] ?? ''}',
                  },
                  'image_url': '${current['image_url'] ?? ''}', 'today_claims': _int(current['today_claims']),
                });
              }, child: const Text('حفظ الجائزة')),
            ],
          )),
        )),
      ),
    );


    if (result == null || !mounted) return;

    if (result['is_fallback'] == true && isDefault) {
      _unsetOtherFallbacks('${result['id']}', campaign);
    }
    if ('${result['id']}'.startsWith('local_')) {
      final index = _rewardCreates.indexWhere((r) => r['id'] == result['id']);
      if (index >= 0) {
        _rewardCreates[index] = result;
      } else {
        _rewardCreates.add(result);
      }
    } else if (editing) {
      _rewardUpdates['${result['id']}'] = {...?_rewardUpdates['${result['id']}'], ...result};
    } else {
      _rewardCreates.add(result);
    }
    if (mounted) setState(() {});
  }

  void _unsetOtherFallbacks(String selectedId, Map<String, dynamic> campaign) {
    for (final r in _itemsOf(campaign)) {
      final id = '${r['id']}';
      if (id == selectedId || r['is_fallback'] != true) continue;
      if (id.startsWith('local_')) {
        final index = _rewardCreates.indexWhere((e) => '${e['id']}' == id);
        if (index >= 0) _rewardCreates[index] = {..._rewardCreates[index], 'is_fallback': false};
      } else {
        _rewardUpdates[id] = {...?_rewardUpdates[id], 'is_fallback': false};
      }
    }
  }

  String _chancePreset(double weight) {
    if (weight <= 3) return 'low';
    if (weight >= 15) return 'high';
    return 'medium';
  }

  Future<void> _showPastCampaign(Map<String, dynamic> c) async {
    final stats = Map<String, dynamic>.from(c['stats'] as Map? ?? const {});
    final items = _itemsOf(c);
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${c['name']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text('${_shortDate(_date(c['starts_at']))} → ${_shortDate(_date(c['ends_at']))}', style: const TextStyle(color: AdminPalette.muted)),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _miniStat('مشاركات', '${stats['claims'] ?? 0}'),
              _miniStat('مكشوف', '${stats['revealed'] ?? 0}'),
              _miniStat('جوائز', '${items.length}'),
            ]),
            if (items.isNotEmpty) ...[
              const Divider(height: 26),
              ...items.map((r) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${r['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(_rewardValueLabel(r)),
              )),
            ],
            const SizedBox(height: 10),
            OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
          ],
        ),
      ),
    );
  }
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
