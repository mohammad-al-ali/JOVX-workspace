import '../../core/utils/admin_numbers.dart';
import 'package:flutter/material.dart';

import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/network/admin_api.dart';
import '../../core/media/admin_image_uploads.dart';
import '../../core/platform/admin_media_picker.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_catalog_browser.dart';
import '../../widgets/admin_weekly_records.dart';

class AdsAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  final String role;
  final bool embedded, rewardedOnly;
  final bool createOnOpen;
  final bool historyOnly;
  const AdsAdminScreen({
    super.key,
    required this.repository,
    required this.role,
    this.embedded=false,
    this.rewardedOnly=false,
    this.createOnOpen=false,
    this.historyOnly=false,
  });
  @override
  State<AdsAdminScreen> createState() => AdsAdminScreenState();
}

class AdsAdminScreenState extends State<AdsAdminScreen> {
  Map<String, dynamic>? data;
  bool loading = true, busy = false;
  String error = '';
  int _loadRevision=0;
  final search=TextEditingController();
  String statusFilter='';
  @override void dispose(){search.dispose();super.dispose();}
  Future<void> refresh() async {if(!busy)await _load();}
  bool get runtimeEnabled => data?['runtime_enabled'] == true;
  String get runtimeMode => s(data?['runtime_mode']);
  bool get controlledLaunch => runtimeMode == 'controlled_launch';
  int get controlledLaunchAllowedCount =>
      i(data?['controlled_launch_allowed_count']);
  AdminCapabilities get capabilities => AdminCapabilities.forRole(widget.role);
  bool get canManageRuntime =>
      data?['can_manage_runtime'] == true ||
      capabilities.allows(AdminCapability.adsRuntimeManagement);
  bool get canMarkPaid =>
      data?['can_mark_paid'] == true ||
      capabilities.allows(AdminCapability.adsPaymentManagement);
  List<Map<String, dynamic>> get campaigns => mapList(data?['campaigns']).where((c)=>!widget.rewardedOnly || s(c['campaign_type'])=='rewarded_video').toList();
  List<Map<String, dynamic>> get partners => mapList(data?['partners']);
  List<Map<String, dynamic>> get products => mapList(data?['products']);
  List<Map<String, dynamic>> get rewardCycles =>
      mapList(data?['reward_cycles']);
  List<Map<String, dynamic>> get placements => mapList(data?['placements']);
  List<Map<String, dynamic>> get enabledPlacements =>
      placements.where((e) => b(e['is_enabled']) && (!widget.rewardedOnly || s(e['code'])=='rewarded_watch')).toList();
  Map<String, dynamic> get network => mapOf(data?['rewarded_network']);

  @override
  void initState() {
    super.initState();
    _load().then((_) {
      if (mounted && widget.createOnOpen && !loading && error.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _create(); });
      }
    });
  }

  Future<void> _load() async {
    if(!mounted)return;
    final revision=++_loadRevision;
    loading = true;
    error = '';
    if (mounted) setState(() {});
    try {
      final result = await widget.repository.adsOverview();
      if(!mounted || revision!=_loadRevision)return;
      data=result;
    } catch (e) {
      if(mounted && revision==_loadRevision)error=e is AdminApiException?adminErrorText(e):'تعذر تحميل الفيديوهات والإعلانات.';
    } finally {
      if(mounted && revision==_loadRevision)setState(()=>loading=false);
    }
  }

  Future<void> _toggleRuntime(bool enabled) async {
    if (busy || !canManageRuntime) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(enabled ? 'تشغيل JOVX Ads؟' : 'إيقاف JOVX Ads؟'),
        content: Text(
          enabled
              ? 'سيتم تشغيل الإعلانات مع الحفاظ على وضع الإطلاق الحالي وقائمة الاختبار.'
              : 'ستتوقف قرارات الإعلانات بدون حذف الحملات أو الإحصائيات.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(enabled ? 'تشغيل' : 'إيقاف'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || busy) return;
    busy = true;
    setState(() {});
    try {
      await widget.repository.setAdsRuntime(enabled);
      if (mounted) {
        showAdminSnack(
          context,
          enabled ? 'تم تشغيل JOVX Ads.' : 'تم إيقاف JOVX Ads.',
        );
      }
      await _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث القائمة وحاول مجددًا.', error: true);
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _create() async {
    if(busy || loading || error.isNotEmpty)return;
    if (enabledPlacements.isEmpty) {
      showAdminSnack(context, 'لا توجد مساحة إعلانية مفعّلة.', error: true);
      return;
    }
    final draft = await showDialog<_AdDraft>(
      context: context,
      builder: (_) => widget.rewardedOnly ? const _RewardVideoDialog() : _CreateAdDialog(
        partners: partners,
        products: products,
        rewardCycles: rewardCycles,
        placements: enabledPlacements,
      ),
    );
    if (draft == null || busy || !mounted) return;
    busy = true;
    setState(() {});
    try {
      final created = await widget.repository.createAdCampaign(
        partnerId: draft.partnerId,
        advertiserName: draft.advertiserName,
        campaignType: draft.type,
        placementCode: draft.placement,
        name: draft.name,
        title: draft.title,
        subtitle: draft.subtitle,
        offerText: draft.offer,
        ctaLabel: draft.cta,
        disclaimer: draft.disclaimer,
        destinationType: draft.destinationType,
        destinationId: draft.destinationId,
        priorityWeight: draft.priorityWeight,
        city: draft.city,
        category: draft.category,
        frequencyCap: draft.frequencyCap,
        days: draft.days,
        price: draft.price,
        rewardPoints: draft.rewardPoints,
        rewardTargetCompletions: draft.rewardTarget,
        videoDurationSeconds: draft.videoDurationSeconds,
      );
      final campaign = mapOf(created['campaign']),
          creative = mapOf(created['creative']);
      final campaignId = s(campaign['id']), creativeId = s(creative['id']);
      if (campaignId.isEmpty || creativeId.isEmpty) throw const AdminApiException('ADS_CREATE_RESPONSE_INVALID');
      if (draft.mediaPath.isNotEmpty && campaignId.isNotEmpty) {
        final upload = await widget.repository.uploadAdMedia(
          campaignId: campaignId,
          filePath: draft.mediaPath,
        );
        final path = s(upload['path']);
        if (path.isEmpty) throw const AdminApiException('MEDIA_UPLOAD_FAILED');
        if (path.isNotEmpty && creativeId.isNotEmpty) {
          await widget.repository.updateAdCreative(
            creativeId: creativeId,
            imagePath: draft.rewarded ? null : path,
            videoPath: draft.rewarded ? path : null,
            videoDurationSeconds: draft.rewarded
                ? draft.videoDurationSeconds
                : null,
          );
        }
      }
      if (draft.activate &&
          (draft.price == null || draft.price == 0) &&
          campaignId.isNotEmpty) {
        await widget.repository.setAdCampaignStatus(campaignId, 'active');
      }
      if (mounted) {
        showAdminSnack(
          context,
          draft.price != null && draft.price! > 0
              ? 'تم إنشاء الحملة. أكّد الدفع ثم شغّلها.'
              : draft.rewarded
              ? 'تم إنشاء فيديو «شاهد واربح».'
              : 'تم إنشاء الحملة الإعلانية.',
        );
      }
      await _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, '${e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية.'} إذا ظهرت مسودة فاستخدم «إكمال رفع الفيديو» بدل إنشاء فيديو جديد.', error: true);
      await _load();
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _markPaid(Map<String, dynamic> c) async {
    if (busy || !canMarkPaid) return;
    final id = s(c['id']);
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تأكيد تحصيل الدفع'),
        content: Text(
          'تأكيد استلام ${money(i(c['agreed_price']))} لهذه الحملة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تم التحصيل'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || busy) return;
    busy = true;
    setState(() {});
    try {
      await widget.repository.setAdPaymentStatus(id, 'paid');
      if (mounted) showAdminSnack(context, 'تم تأكيد الدفع. يمكنك الآن تشغيل الفيديو.');
      await _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث القائمة وحاول مجددًا.', error: true);
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _status(String id, String status) async {
    if (busy) return;
    if(status=='completed'){
      final confirmed=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
        title:const Text('إنهاء الحملة؟'),content:const Text('سيتوقف عرضها وتبقى نتائجها محفوظة.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('رجوع')),
          FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('تأكيد الإنهاء'))]));
      if(confirmed!=true || !mounted || busy)return;
    }
    busy = true;
    setState(() {});
    try {
      await widget.repository.setAdCampaignStatus(id, status);
      await _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث القائمة وحاول مجددًا.', error: true);
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _deleteTest(Map<String, dynamic> c) async {
    if (busy || !s(c['name']).startsWith('[TEST]')) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف الحملة التجريبية؟'),
        content: const Text('سيتم حذف الحملة وقياساتها التجريبية فقط.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || busy) return;
    busy = true;
    setState(() {});
    try {
      await widget.repository.deleteAdCampaign(s(c['id']));
      await _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. حدّث القائمة وحاول مجددًا.', error: true);
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows=campaigns.where((c)=>
      catalogSearchText('${s(c['name'])} ${s(mapOf(c['advertiser'])['display_name'])}').contains(catalogSearchText(search.text)) &&
      (widget.historyOnly || !const {'completed','cancelled','expired','rejected'}.contains(c['status'])) &&
      (statusFilter.isEmpty || (statusFilter=='ended'?const {'completed','cancelled','expired','rejected'}.contains(c['status']):c['status']==statusFilter))).toList();
    final body=loading?const Center(child:CircularProgressIndicator()):error.isNotEmpty
      ?Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(error),TextButton(onPressed:refresh,child:const Text('إعادة المحاولة'))])))
      :RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(16,10,16,24),children:[
        if (!widget.historyOnly) ...[
          if (widget.rewardedOnly) Card(child: ListTile(
            leading: const Icon(Icons.video_call_outlined, color: AdminPalette.emerald),
            title: const Text('شاهد واربح'),
            subtitle: const Text('إنشاء فيديو'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: busy ? null : _create,
          )) else FilledButton.icon(onPressed:busy?null:_create, icon:const Icon(Icons.add), label:const Text('إنشاء حملة')),
          if(widget.rewardedOnly) Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(
            !runtimeEnabled?'عرض الإعلانات متوقف حاليًا.':controlledLaunch?'الظهور متاح لحسابات الاختبار فقط.':'النقاط تُمنح بعد اكتمال المشاهدة والتحقق منها.')),
        ],
        ...[
        TextField(controller:search,onChanged:(_)=>setState((){}),decoration:InputDecoration(
          hintText:widget.rewardedOnly?'ابحث عن فيديو أو معلن':'ابحث عن حملة أو معلن',prefixIcon:const Icon(Icons.search),
          suffixIcon:search.text.isEmpty?null:IconButton(tooltip:'مسح البحث',onPressed:()=>setState(search.clear),icon:const Icon(Icons.close)))),
        SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
          for(final entry in {'':'الكل','active':'تعمل الآن','paused':'متوقفة','draft':'مسودة',if(widget.historyOnly)'ended':'منتهية'}.entries)
            Padding(padding:const EdgeInsetsDirectional.only(end:6),child:ChoiceChip(label:Text(entry.value),selected:statusFilter==entry.key,onSelected:(_)=>setState(()=>statusFilter=entry.key))),
        ])),
        if(search.text.isNotEmpty || statusFilter.isNotEmpty) Align(alignment:AlignmentDirectional.centerStart,child:TextButton(
          onPressed:()=>setState((){search.clear();statusFilter='';}),child:const Text('مسح البحث والفلاتر'))),
        if(rows.isEmpty) Padding(padding:const EdgeInsets.all(20),child:Text(campaigns.isEmpty
          ?(widget.rewardedOnly?'لا توجد فيديوهات بعد.':'لا توجد حملات بعد.'):'لا توجد نتائج مطابقة.'))
        else if (!widget.historyOnly) ...rows.map(_campaignCard)
        else AdminWeeklyRecords(rows:rows,storageKey:widget.rewardedOnly?'rewarded-videos':'ads',
          needsAction:(c)=>!const {'completed','cancelled','expired','rejected'}.contains(c['status']),recordBuilder:_campaignCard),
        ],
        if (!widget.historyOnly) ...[
        const SizedBox(height:12),
        Card(child:ExpansionTile(title:const Text('إحصاءات القسم'),children:[_summary()])),
        _advancedSettingsCard(),
        ],
      ]));
    return widget.embedded?body:Scaffold(appBar:AppBar(title:Text(widget.historyOnly?(widget.rewardedOnly?'سجل الفيديوهات':'سجل الحملات الإعلانية'):widget.rewardedOnly?'شاهد واربح':'الإعلانات'),
      actions:[IconButton(tooltip:'تحديث',onPressed:busy||loading?null:refresh,icon:const Icon(Icons.refresh))]),body:body);
  }

  Widget _advancedSettingsCard() => Card(
    child: ExpansionTile(
      leading: const Icon(Icons.tune_outlined),
      title: const Text(
        'إعدادات الإعلانات',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      subtitle: const Text('التشغيل، المساحات والشبكة الخارجية'),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      children: [
        _runtimeCard(),
        const SizedBox(height: 10),
        _networkCard(),
        const SizedBox(height: 10),
        _placementStrip(),
      ],
    ),
  );

  Widget _runtimeCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: runtimeEnabled
          ? AdminPalette.greenSoft
          : AdminPalette.warning.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: runtimeEnabled
            ? AdminPalette.emerald.withValues(alpha: .25)
            : AdminPalette.warning.withValues(alpha: .24),
      ),
    ),
    child: Row(
      children: [
        Icon(
          runtimeEnabled ? Icons.campaign : Icons.pause_circle_outline,
          color: runtimeEnabled ? AdminPalette.emerald : AdminPalette.warning,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                runtimeEnabled
                    ? (controlledLaunch
                          ? 'وضع الاختبار مفعّل'
                          : 'محرك JOVX Ads مفعّل')
                    : 'محرك JOVX Ads متوقف',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              Text(
                runtimeEnabled
                    ? (controlledLaunch
                          ? 'الظهور محصور حاليًا في $controlledLaunchAllowedCount حساب اختبار.'
                          : 'الحملات المؤهلة يمكن أن تظهر للأعضاء.')
                    : 'يمكن تجهيز الحملات بأمان أثناء الإيقاف.',
                style: const TextStyle(fontSize: 11, color: AdminPalette.muted),
              ),
            ],
          ),
        ),
        if (canManageRuntime)
          Switch(
            value: runtimeEnabled,
            onChanged: busy ? null : _toggleRuntime,
          ),
      ],
    ),
  );
  Widget _networkCard() {
    final enabled = b(network['enabled']),
        provider = s(network['provider'], 'unconfigured');
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AdminPalette.ink.withValues(alpha: .035),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.language : Icons.link_off,
            color: enabled ? AdminPalette.emerald : AdminPalette.muted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'إعلانات الشبكة الخارجية',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  enabled
                      ? 'مربوطة عبر $provider · ${i(network['points_per_view'])} نقطة/مشاهدة'
                      : 'غير مربوطة بعد — لن تظهر للأعضاء حتى إضافة مزود حقيقي.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AdminPalette.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placementStrip() => Wrap(
    spacing: 7,
    runSpacing: 7,
    children: placements
        .map(
          (p) => Chip(
            avatar: Icon(
              b(p['is_enabled']) ? Icons.check_circle_outline : Icons.block,
              size: 16,
            ),
            label: Text(
              '${_placementName(s(p['code']))} · ${b(p['is_enabled']) ? 'مفعّلة' : 'غير متاحة'}',
            ),
            backgroundColor: b(p['is_enabled'])
                ? AdminPalette.greenSoft
                : AdminPalette.ink.withValues(alpha: .04),
          ),
        )
        .toList(),
  );
  Widget _summary() {
    final active = campaigns.where((e) => s(e['status']) == 'active').length;
    var impressions = 0, clicks = 0, rewarded = 0, rewardPoints = 0;
    for (final campaign in campaigns) {
      rewarded += i(campaign['rewarded_completed']);
      rewardPoints += i(campaign['rewarded_points_issued']);
      for (final metric in mapList(campaign['metrics'])) {
        impressions += i(metric['impressions']);
        clicks += i(metric['clicks']);
      }
    }
    final values = [
      ('نشطة', '$active', Icons.play_circle_outline),
      ('ظهور', '$impressions', Icons.visibility_outlined),
      ('نقر', '$clicks', Icons.touch_app_outlined),
      ('مشاهدات مكافأة', '$rewarded', Icons.play_circle_fill_outlined),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - 8) / 2;
        return Column(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: values
                  .map(
                    (value) => SizedBox(
                      width: tileWidth,
                      child: _metric(value.$1, value.$2, value.$3),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: _metric(
                'نقاط الإعلانات',
                '$rewardPoints',
                Icons.stars_outlined,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _metric(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
    decoration: BoxDecoration(
      color: AdminPalette.greenSoft,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        Icon(icon, size: 18, color: AdminPalette.emerald),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: AdminPalette.muted),
        ),
      ],
    ),
  );
  Future<void> _completeVideo(Map<String, dynamic> campaign, Map<String, dynamic> creative) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final video = await AdminMediaPicker.pickVideo();
      if (video == null || !mounted) return;
      final upload = await widget.repository.uploadAdMedia(campaignId: s(campaign['id']), filePath: video.path);
      final path = s(upload['path']);
      if (path.isEmpty) throw const AdminApiException('MEDIA_UPLOAD_FAILED');
      await widget.repository.updateAdCreative(creativeId: s(creative['id']), videoPath: path, videoDurationSeconds: video.durationSeconds);
      if (mounted) showAdminSnack(context, 'تم رفع الفيديو. يمكنك تشغيله بعد تأكيد الدفع إن وُجد.');
      await _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e is AdminApiException ? adminErrorText(e) : 'تعذر اختيار أو رفع الفيديو. اختر MP4 مدته 5–120 ثانية وحجمه حتى 20 MB.', error: true);
    } finally { if (mounted) setState(() => busy = false); }
  }

  Widget _campaignCard(Map<String, dynamic> c) {
    final advertiser = mapOf(c['advertiser']),
        creatives = mapList(c['creatives']),
        placement = creatives.isEmpty
            ? ''
            : s(creatives.first['placement_code']),
        billingRows = c['billing'] is Map ? [mapOf(c['billing'])] : mapList(c['billing']),
        billing = billingRows.isEmpty ? <String, dynamic>{} : billingRows.first,
        payment = s(
          billing['payment_status'],
          i(c['agreed_price']) > 0 ? 'unpaid' : 'waived',
        ),
        status = s(c['status']),
        price = i(c['agreed_price']),
        rewarded = s(c['campaign_type']) == 'rewarded_video';
    var impressions = 0, clicks = 0;
    for (final m in mapList(c['metrics'])) {
      impressions += i(m['impressions']);
      clicks += i(m['clicks']);
    }
    final videoReady = !rewarded || creatives.any((creative) => s(creative['video_path']).isNotEmpty);
    final paymentReady = price <= 0 || const {'paid', 'waived'}.contains(payment);
    final completed = i(c['rewarded_completed']),
        target = i(c['reward_target_completions']),
        pointsIssued = i(c['rewarded_points_issued']);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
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
                      Text(
                        s(c['name']),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${s(advertiser['display_name'])} · ${_placementName(placement)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminPalette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusChip(status),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _miniChip(_typeName(s(c['campaign_type']))),
                _miniChip(_paymentName(payment), warning: payment == 'unpaid'),
                if (price > 0) _miniChip(money(price)),
                if (rewarded) _miniChip('+${i(c['reward_points'])} نقطة'),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              rewarded
                  ? 'مشاهدات مكتملة $completed${target > 0 ? ' / $target' : ''} · نقاط موزعة $pointsIssued'
                  : 'ظهور $impressions · نقر $clicks',
              style: const TextStyle(fontSize: 12),
            ),
            if (rewarded && target > 0) ...[
              const SizedBox(height: 7),
              LinearProgressIndicator(
                value: (completed / target).clamp(0, 1).toDouble(),
                minHeight: 6,
                borderRadius: BorderRadius.circular(99),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (rewarded && creatives.isNotEmpty && s(creatives.first['video_path']).isEmpty)
                  OutlinedButton.icon(onPressed: busy ? null : () => _completeVideo(c, creatives.first), icon: const Icon(Icons.upload_file), label: const Text('إكمال رفع الفيديو')),
                if (payment == 'unpaid' && price > 0 && canMarkPaid)
                  FilledButton.tonal(
                    onPressed: busy ? null : () => _markPaid(c),
                    child: const Text('تأكيد الدفع'),
                  ),
                if (status != 'active' &&
                    status != 'completed' &&
                    status != 'cancelled')
                  FilledButton.tonal(
                    onPressed: busy || !paymentReady || !videoReady
                        ? null
                        : () => _status(s(c['id']), 'active'),
                    child: const Text('تشغيل'),
                  ),
                if (status == 'active')
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => _status(s(c['id']), 'paused'),
                    child: const Text('إيقاف مؤقت'),
                  ),
                if (status != 'completed' && status != 'cancelled')
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => _status(s(c['id']), 'completed'),
                    child: const Text('إنهاء'),
                  ),
                if (s(c['name']).startsWith('[TEST]'))
                  IconButton(
                    tooltip: 'حذف الحملة التجريبية',
                    onPressed: busy ? null : () => _deleteTest(c),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AdminPalette.danger,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) => Chip(
    label: Text(
      _statusName(status),
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
    ),
    visualDensity: VisualDensity.compact,
  );
  Widget _miniChip(String text, {bool warning = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: warning
          ? AdminPalette.warning.withValues(alpha: .10)
          : AdminPalette.ink.withValues(alpha: .04),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: warning ? AdminPalette.warning : AdminPalette.muted,
      ),
    ),
  );
}

class _CreateAdDialog extends StatefulWidget {
  final List<Map<String,dynamic>> partners,products,rewardCycles,placements;
  const _CreateAdDialog({required this.partners,required this.products,required this.rewardCycles,required this.placements});
  @override State<_CreateAdDialog> createState()=>_CreateAdDialogState();
}
class _CreateAdDialogState extends State<_CreateAdDialog>{
  late String placement;
  String partnerId='',destinationType='partner',destinationId='',mediaPath='';
  int videoDurationSeconds=0,days=7,frequency=5;
  double priority=1;
  bool activateNow=true;
  final name=TextEditingController(),title=TextEditingController(),subtitle=TextEditingController(),offer=TextEditingController(),disclaimer=TextEditingController(),cta=TextEditingController(text:'اكتشف'),city=TextEditingController(),category=TextEditingController(),price=TextEditingController(),advertiserName=TextEditingController(),rewardPoints=TextEditingController(text:'5'),rewardTarget=TextEditingController(text:'1000');
  bool get rewarded=>placement=='rewarded_watch';
  @override void initState(){super.initState();placement=widget.placements.isEmpty?'home_spotlight':s(widget.placements.first['code']);if(widget.partners.isNotEmpty)partnerId=s(widget.partners.first['id']);_sync();}
  void _sync(){if(rewarded){destinationType='none';destinationId='';cta.text='شاهد الآن';frequency=1;}else{if(destinationType=='none')destinationType='partner';if(partnerId.isNotEmpty&&['partner','offer'].contains(destinationType))destinationId=partnerId;if(cta.text=='شاهد الآن')cta.text='اكتشف';}}
  int? get parsedPrice{final t=price.text.trim();if(t.isEmpty)return null;final n=parseAdminDecimal(t);return n==null?null:(n*100).round();}
  bool get paidCampaign=>(parsedPrice??0)>0;
  bool get destinationOk=>rewarded||destinationType=='none'||destinationType=='store'||(['partner','offer'].contains(destinationType)&&partnerId.isNotEmpty)||(destinationType=='product'&&destinationId.isNotEmpty)||(destinationType=='rewards'&&destinationId.isNotEmpty);
  bool get canSubmit{final base=name.text.trim().isNotEmpty&&title.text.trim().isNotEmpty; if(!base)return false;if(rewarded){final rp=parseAdminWholeNumber(rewardPoints.text)??0,rt=parseAdminWholeNumber(rewardTarget.text)??0;return (partnerId.isNotEmpty||advertiserName.text.trim().isNotEmpty)&&mediaPath.isNotEmpty&&videoDurationSeconds>=5&&rp>=1&&rp<=100&&rt>0;}return partnerId.isNotEmpty&&mediaPath.isNotEmpty;}
  @override void dispose(){for(final c in [name,title,subtitle,offer,disclaimer,cta,city,category,price,advertiserName,rewardPoints,rewardTarget]) { c.dispose(); } super.dispose();}
  @override Widget build(BuildContext context)=>AlertDialog(title:Text(rewarded?'إضافة فيديو شاهد واربح':'إنشاء حملة إعلانية'),content:SizedBox(width:560,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[DropdownButtonFormField<String>(initialValue:placement,decoration:const InputDecoration(labelText:'مكان الإعلان'),items:widget.placements.map((p)=>DropdownMenuItem(value:s(p['code']),child:Text(_placementName(s(p['code']))))).toList(),onChanged:(v)=>setState((){placement=v??placement;mediaPath='';videoDurationSeconds=0;_sync();})),const SizedBox(height:10),if(rewarded)...[DropdownButtonFormField<String>(initialValue:partnerId.isEmpty?'':partnerId,decoration:const InputDecoration(labelText:'المعلن (شريك اختياري)'),items:[const DropdownMenuItem(value:'',child:Text('معلن خارجي / محلي')), ...widget.partners.map((p)=>DropdownMenuItem(value:s(p['id']),child:Text(s(p['name']))))],onChanged:(v)=>setState(()=>partnerId=v??'')),if(partnerId.isEmpty)...[const SizedBox(height:8),TextField(controller:advertiserName,onChanged:(_)=>setState((){}),decoration:const InputDecoration(labelText:'اسم المعلن'))]]else DropdownButtonFormField<String>(initialValue:partnerId.isEmpty?null:partnerId,decoration:const InputDecoration(labelText:'الشريك'),items:widget.partners.map((p)=>DropdownMenuItem(value:s(p['id']),child:Text(s(p['name'])))).toList(),onChanged:(v)=>setState((){partnerId=v??'';_sync();})),const SizedBox(height:10),TextField(controller:name,onChanged:(_)=>setState((){}),decoration:const InputDecoration(labelText:'اسم الحملة')),const SizedBox(height:8),TextField(controller:title,onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:rewarded?'عنوان الفيديو':'العنوان')),const SizedBox(height:8),TextField(controller:subtitle,decoration:const InputDecoration(labelText:'وصف قصير')),if(rewarded)...[const SizedBox(height:10),Row(children:[Expanded(child:TextField(controller:rewardPoints,onChanged:(_)=>setState((){}),keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'النقاط لكل مشاهدة',helperText:'1–100 نقطة'))),const SizedBox(width:8),Expanded(child:TextField(controller:rewardTarget,onChanged:(_)=>setState((){}),keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'عدد المشاهدات المطلوب')))]),const SizedBox(height:10),Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:AdminPalette.greenSoft,borderRadius:BorderRadius.circular(14)),child:Row(children:[const Icon(Icons.video_library_outlined,color:AdminPalette.emerald),const SizedBox(width:8),Expanded(child:Text(mediaPath.isEmpty?'اختر فيديو MP4 (5–120 ثانية، حتى 20MB)':'تم اختيار الفيديو · $videoDurationSeconds ثانية',style:const TextStyle(fontSize:12))),OutlinedButton.icon(onPressed:()async{final v=await AdminMediaPicker.pickVideo();if(v!=null&&mounted)setState((){mediaPath=v.path;videoDurationSeconds=v.durationSeconds;});},icon:const Icon(Icons.video_file_outlined),label:const Text('فيديو'))]))]else...[const SizedBox(height:10),Row(children:[Expanded(child:Text(mediaPath.isEmpty?'لم يتم اختيار صورة':'تم اختيار الصورة',style:const TextStyle(fontSize:12))),OutlinedButton.icon(onPressed:()async{final image=await pickImageWithPreview(context,pick:AdminMediaPicker.pickImage,spec:AdminImageUploads.legacyAd,confirmLabel:ImageUploadStrings.use);if(image!=null&&mounted)setState(()=>mediaPath=image.value);},icon:const Icon(Icons.image_outlined),label:const Text('صورة'))]),const SizedBox(height:10),DropdownButtonFormField<String>(initialValue:destinationType,decoration:const InputDecoration(labelText:'وجهة الإعلان'),items:[const DropdownMenuItem(value:'partner',child:Text('صفحة الشريك')),const DropdownMenuItem(value:'offer',child:Text('تفاصيل + طلب العرض')),if(widget.products.isNotEmpty)const DropdownMenuItem(value:'product',child:Text('منتج من المتجر')),const DropdownMenuItem(value:'store',child:Text('المتجر')),if(widget.rewardCycles.isNotEmpty)const DropdownMenuItem(value:'rewards',child:Text('الجوائز / السحوبات')),const DropdownMenuItem(value:'none',child:Text('معلومات فقط'))],onChanged:(v)=>setState((){destinationType=v??'partner';_sync();})),if(destinationType=='product')...[const SizedBox(height:8),DropdownButtonFormField<String>(initialValue:widget.products.any((p)=>s(p['id'])==destinationId)?destinationId:null,decoration:const InputDecoration(labelText:'المنتج'),items:widget.products.map((p)=>DropdownMenuItem(value:s(p['id']),child:Text(s(p['name'])))).toList(),onChanged:(v)=>setState(()=>destinationId=v??''))],if(destinationType=='rewards')...[const SizedBox(height:8),DropdownButtonFormField<String>(initialValue:widget.rewardCycles.any((r)=>s(r['id'])==destinationId)?destinationId:null,decoration:const InputDecoration(labelText:'دورة الجوائز'),items:widget.rewardCycles.map((r)=>DropdownMenuItem(value:s(r['id']),child:Text(s(r['title'])))).toList(),onChanged:(v)=>setState(()=>destinationId=v??''))]],const SizedBox(height:10),ExpansionTile(tilePadding:EdgeInsets.zero,title:const Text('تفاصيل إضافية'),children:[TextField(controller:offer,decoration:const InputDecoration(labelText:'نص العرض (اختياري)')),const SizedBox(height:8),TextField(controller:cta,decoration:const InputDecoration(labelText:'نص الزر')),const SizedBox(height:8),TextField(controller:city,decoration:const InputDecoration(labelText:'المدينة (اختياري)')),const SizedBox(height:8),TextField(controller:category,decoration:const InputDecoration(labelText:'التصنيف (اختياري)')),const SizedBox(height:8),DropdownButtonFormField<double>(initialValue:priority,decoration:const InputDecoration(labelText:'الأولوية'),items:const [DropdownMenuItem(value:1,child:Text('عادية')),DropdownMenuItem(value:1.5,child:Text('Premium')),DropdownMenuItem(value:2,child:Text('أولوية أولى'))],onChanged:(v)=>setState(()=>priority=v??1)),const SizedBox(height:8),TextField(controller:disclaimer,decoration:const InputDecoration(labelText:'ملاحظة / إخلاء مسؤولية'))]),const SizedBox(height:10),Row(children:[Expanded(child:DropdownButtonFormField<int>(initialValue:days,decoration:const InputDecoration(labelText:'المدة'),items:const [DropdownMenuItem(value:1,child:Text('يوم')),DropdownMenuItem(value:3,child:Text('3 أيام')),DropdownMenuItem(value:7,child:Text('أسبوع')),DropdownMenuItem(value:14,child:Text('أسبوعان')),DropdownMenuItem(value:30,child:Text('شهر'))],onChanged:(v)=>setState(()=>days=v??7))),if(!rewarded)...[const SizedBox(width:8),Expanded(child:DropdownButtonFormField<int>(initialValue:frequency,decoration:const InputDecoration(labelText:'حد الظهور/يوم'),items:const [DropdownMenuItem(value:2,child:Text('2')),DropdownMenuItem(value:5,child:Text('5')),DropdownMenuItem(value:10,child:Text('10')),DropdownMenuItem(value:20,child:Text('20'))],onChanged:(v)=>setState(()=>frequency=v??5)))]]),const SizedBox(height:10),TextField(controller:price,onChanged:(_)=>setState((){}),keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'السعر المتفق عليه (ل.س الجديدة — اختياري)')),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('تشغيل الحملة مباشرة'),subtitle:paidCampaign?const Text('يتاح بعد تأكيد الدفع.'):rewarded?const Text('ستظهر في «شاهد واربح» فقط.'):null,value:activateNow&&!paidCampaign,onChanged:paidCampaign?null:(v)=>setState(()=>activateNow=v))]))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),FilledButton(onPressed:canSubmit&&destinationOk?()=>Navigator.pop(context,_AdDraft(partnerId:partnerId,advertiserName:advertiserName.text.trim(),type:_campaignTypeForPlacement(placement),placement:placement,name:name.text.trim(),title:title.text.trim(),subtitle:subtitle.text.trim(),offer:offer.text.trim(),disclaimer:disclaimer.text.trim(),cta:cta.text.trim(),city:city.text.trim(),category:category.text.trim(),mediaPath:mediaPath,videoDurationSeconds:videoDurationSeconds,destinationType:rewarded?'none':destinationType,destinationId:rewarded?'':destinationId,priorityWeight:priority,days:days,frequencyCap:rewarded?1:frequency,price:parsedPrice,activate:activateNow&&!paidCampaign,rewardPoints:rewarded?(parseAdminWholeNumber(rewardPoints.text)??5):0,rewardTarget:rewarded?(parseAdminWholeNumber(rewardTarget.text)??1000):null)):null,child:const Text('إنشاء'))]);
}

class _AdDraft{
 final String partnerId,advertiserName,type,placement,name,title,subtitle,offer,disclaimer,cta,city,category,mediaPath,destinationType,destinationId;final int videoDurationSeconds,days,frequencyCap,rewardPoints;final int? rewardTarget,price;final double priorityWeight;final bool activate;
 const _AdDraft({required this.partnerId,required this.advertiserName,required this.type,required this.placement,required this.name,required this.title,required this.subtitle,required this.offer,required this.disclaimer,required this.cta,required this.city,required this.category,required this.mediaPath,required this.videoDurationSeconds,required this.destinationType,required this.destinationId,required this.priorityWeight,required this.days,required this.frequencyCap,required this.price,required this.activate,required this.rewardPoints,required this.rewardTarget});
 bool get rewarded=>placement=='rewarded_watch';
}
String _campaignTypeForPlacement(String p)=>switch(p){'home_spotlight'=>'spotlight','offers_featured'=>'featured_offer','partners_sponsored'||'nearby_featured'=>'sponsored_partner','rewarded_watch'=>'rewarded_video',_=>'spotlight'};
String _placementName(String c)=>switch(c){'home_spotlight'=>'واجهة الرئيسية','offers_featured'=>'العروض المميزة','partners_sponsored'=>'الشركاء الممولون','nearby_featured'=>'قريب منك','rewarded_watch'=>'شاهد واربح',_=>c};
String _typeName(String t)=>switch(t){'spotlight'=>'Spotlight','featured_offer'=>'عرض مميز','sponsored_partner'=>'شريك ممول','rewarded_video'=>'فيديو مكافأ',_=>t};
String _statusName(String s)=>switch(s){'active'=>'نشطة','paused'=>'متوقفة','scheduled'=>'مجدولة','completed'=>'منتهية','cancelled'=>'ملغاة',_=>'مسودة'};
String _paymentName(String s)=>switch(s){'paid'=>'مدفوعة','unpaid'=>'بانتظار الدفع','waived'=>'مجانية / معفاة',_=>s};

class _RewardVideoDialog extends StatefulWidget {
  const _RewardVideoDialog();
  @override
  State<_RewardVideoDialog> createState() => _RewardVideoDialogState();
}

class _RewardVideoDialogState extends State<_RewardVideoDialog> {
  final advertiser = TextEditingController(text: 'JOVX');
  final price = TextEditingController(text: '0');
  final points = TextEditingController(text: '5');
  final target = TextEditingController(text: '1000');
  AdminPickedVideo? video;
  int days = 7;
  bool picking = false;
  String error = '';

  @override
  void dispose() {
    advertiser.dispose(); price.dispose(); points.dispose(); target.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    setState(() { picking = true; error = ''; });
    try {
      final selected = await AdminMediaPicker.pickVideo();
      if (mounted && selected != null) setState(() => video = selected);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر اختيار الفيديو. اختر ملف MP4 مدته من 5 إلى 120 ثانية وحجمه حتى 20 MB.');
    } finally { if (mounted) setState(() => picking = false); }
  }

  void submit() {
    final amount = parseAdminDecimal(price.text);
    final reward = parseAdminWholeNumber(points.text);
    final views = parseAdminWholeNumber(target.text);
    if (video == null || advertiser.text.trim().isEmpty || amount == null || !amount.isFinite || amount < 0 || reward == null || reward < 1 || reward > 100 || views == null || views < 1 || views > 10000000) {
      setState(() => error = 'اختر الفيديو وأدخل اسم المعلن، وسعرًا غير سالب، و1–100 نقطة للمشاهدة، وعدد مشاهدات من 1 إلى 10000000.');
      return;
    }
    final label = 'فيديو ${advertiser.text.trim()}';
    Navigator.pop(context, _AdDraft(
      partnerId: '', advertiserName: advertiser.text.trim(), type: 'rewarded_video', placement: 'rewarded_watch',
      name: label, title: label, subtitle: '', offer: '', disclaimer: '', cta: 'شاهد الآن', city: '', category: '',
      mediaPath: video!.path, videoDurationSeconds: video!.durationSeconds, destinationType: 'none', destinationId: '',
      priorityWeight: 1, days: days, frequencyCap: 1, price: (amount * 100).round(), activate: amount == 0,
      rewardPoints: reward, rewardTarget: views,
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('إضافة فيديو'),
    content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(
      mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(onPressed: picking ? null : pick, icon: const Icon(Icons.video_library_outlined),
          label: Text(picking ? 'جارٍ اختيار الفيديو…' : video == null ? 'اختر الفيديو' : 'تغيير الفيديو')),
        Text(video == null ? 'MP4 · من 5 إلى 120 ثانية · حتى 20 MB' : 'مدة الفيديو: ${video!.durationSeconds} ثانية', textAlign: TextAlign.center),
        const SizedBox(height: 16),
        TextField(controller: advertiser, decoration: const InputDecoration(labelText: 'اسم المعلن')),
        const SizedBox(height: 12),
        TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'السعر المتفق عليه (ل.س الجديدة)', helperText: 'أدخل 0 لفيديو مجاني')),
        const SizedBox(height: 12),
        TextField(controller: points, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'نقاط كل مشاهدة مكتملة', helperText: 'من 1 إلى 100 نقطة')),
        const SizedBox(height: 12),
        TextField(controller: target, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد المشاهدات المطلوب', helperText: 'يتوقف الفيديو عند اكتمال العدد')),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(initialValue: days, decoration: const InputDecoration(labelText: 'مدة عرض الفيديو'),
          items: const [DropdownMenuItem(value: 1, child: Text('يوم')), DropdownMenuItem(value: 3, child: Text('3 أيام')), DropdownMenuItem(value: 7, child: Text('أسبوع')), DropdownMenuItem(value: 14, child: Text('أسبوعان')), DropdownMenuItem(value: 30, child: Text('شهر'))],
          onChanged: (v) => setState(() => days = v ?? 7)),
        const SizedBox(height: 12),
        const Text('الفيديو المجاني يُشغّل بعد الرفع. الفيديو المدفوع يبقى مسودة حتى تأكيد الدفع وتشغيله.'),
        if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      ],
    ))),
    actions: [TextButton(onPressed: picking ? null : () => Navigator.pop(context), child: const Text('إلغاء')),
      FilledButton(onPressed: picking ? null : submit, child: const Text('إضافة الفيديو'))],
  );
}
