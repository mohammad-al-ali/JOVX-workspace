import '../../core/focus/admin_focus.dart';
import 'package:flutter/material.dart';

import '../../core/network/admin_api.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';

class PointsControlScreen extends StatefulWidget {
  final AdminRepository repository;
  const PointsControlScreen({super.key, required this.repository});

  @override
  State<PointsControlScreen> createState() => PointsControlScreenState();
}

class PointsControlScreenState extends State<PointsControlScreen> {
  Map<String, dynamic>? data;
  bool loading = true;
  bool saving = false;
  String error = '';
  bool loadFailed=false;
  int _loadRevision=0;
  Future<void> refresh() async {if(!saving)await load();}
  bool get hasGeneralDraft {
    if(data==null)return false;
    final cfg=mapOf(data!['config']);
    return enabled!=(cfg['enabled']!=false);
  }
  bool get hasRolloutDraft {
    if(data==null)return false;
    final cfg=mapOf(data!['config']);
    return partnerPurchaseEnabled!=(cfg['partner_purchase_enabled']==true) || storePurchaseEnabled!=(cfg['store_purchase_enabled']==true) || redemptionEnabled!=(cfg['redemption_enabled']==true);
  }
  bool get hasUnsavedChanges => hasGeneralDraft || hasRolloutDraft;

  bool enabled = true;
  bool partnerPurchaseEnabled = false;
  bool storePurchaseEnabled = false;
  bool redemptionEnabled = false;
  String role = '';
  Map<String, dynamic> gates = const {};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({String? savedSection}) async {
    if(!mounted)return;
    final revision=++_loadRevision;
    final keepGeneral=hasGeneralDraft && savedSection!='general';
    final keepRollout=hasRolloutDraft && savedSection!='rollout';
    setState(() { loading=true;error=''; });
    try {
      final result=await widget.repository.pointsOverview();
      if(!mounted || revision!=_loadRevision)return;
      final cfg=mapOf(result['config']);
      if(!keepGeneral){
        enabled=cfg['enabled']!=false;
      }
      if(!keepRollout){
        partnerPurchaseEnabled=cfg['partner_purchase_enabled']==true;
        storePurchaseEnabled=cfg['store_purchase_enabled']==true;
        redemptionEnabled=cfg['redemption_enabled']==true;
      }
      data=result;loadFailed=false;role=s(result['role']);gates=mapOf(result['gates']);
    } catch(e){
      if(mounted && revision==_loadRevision){loadFailed=true;error=e is AdminApiException?adminErrorText(e):'تعذر تحميل النقاط. حاول مجددًا.';}
    } finally {if(mounted && revision==_loadRevision)setState(()=>loading=false);}
  }

  Future<void> save() async {
    if(saving || loading || loadFailed)return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() { saving = true; error = ''; });
    try {
      await widget.repository.savePointsConfig(
        dailyLoginPoints: 0,
        enabled: enabled,
        dailyLoginEnabled: false,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ إعدادات النقاط.')));
      }
      await load(savedSection:'general');
    } catch (e) {
      error = e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. احتفظنا بتعديلاتك؛ حاول مجدداً.';
    } finally {
      saving = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> saveRollout() async {
    if(saving || loading || loadFailed)return;
    if (role != 'super_admin') {
      setState(() => error = 'تفعيل قنوات النقاط محصور بالمدير الأعلى.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد إعدادات قنوات النقاط'),
        content: const Text(
          'سيتم تطبيق الحالات المحددة فوراً من الخادم. قاعدة الكسب ثابتة: '
          'نقطة لكل 100 ل.س، والاستبدال بقيمة 1 ل.س للنقطة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد التغييرات'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() { saving = true; error = ''; });
    try {
      await widget.repository.setPointsRollout(
        partnerPurchaseEnabled: partnerPurchaseEnabled,
        storePurchaseEnabled: storePurchaseEnabled,
        redemptionEnabled: redemptionEnabled,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ إعدادات قنوات النقاط.')),
        );
      }
      await load(savedSection:'rollout');
    } catch (e) {
      error = e is AdminApiException ? adminErrorText(e) : 'تعذر إتمام العملية. احتفظنا بتعديلاتك؛ حاول مجدداً.';
    } finally {
      saving = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if(loadFailed) {
      return Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
      Text(error),TextButton(onPressed:refresh,child:const Text('إعادة المحاولة'))])));
    }

    final isSuperAdmin = role == 'super_admin';
    final canEnableStore = gates['can_enable_store_purchase'] == true;
    final canEnableRedemption = gates['can_enable_redemption'] == true;
    final rewardProducts = i(gates['reward_products']);

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          if (error.isNotEmpty)
            Padding(padding: const EdgeInsets.all(12), child: Text(error, style: const TextStyle(color: AdminPalette.danger))),
          if (hasUnsavedChanges)
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('لديك تعديلات غير محفوظة.')),
          _Card(
            title: 'تشغيل النقاط',
            subtitle: 'المكافأة اليومية تُدار من «امسح واربح».',
            child: Column(children: [
              SwitchListTile.adaptive(
                value: enabled,
                onChanged: saving ? null : (v) => setState(() {
                  enabled = v;
                  if (!v) {
                    partnerPurchaseEnabled = false;
                    storePurchaseEnabled = false;
                    redemptionEnabled = false;
                  }
                }),
                title: const Text('نظام النقاط فعال'),
                secondary: const Icon(Icons.power_settings_new),
              ),
          FilledButton.icon(
            onPressed: saving ? null : save,
            icon: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_outlined),
            label: Text(saving ? 'جاري الحفظ...' : 'حفظ الإعدادات العامة'),
          ),
            ]),
          ),
          const SizedBox(height: 12),
          _Card(
            title: 'الكسب والاستبدال',
            subtitle: isSuperAdmin
                ? 'الكسب يضيف نقاطًا للزبون بعد الشراء، والاستبدال يتيح صرف رصيده في متجر النقاط. احفظ لتطبيق التغييرات.'
                : 'للعرض فقط؛ التفعيل محصور بالمدير الأعلى.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile.adaptive(
                  value: partnerPurchaseEnabled,
                  onChanged: saving || !isSuperAdmin ? null : (value) {
                    setState(() => partnerPurchaseEnabled = value);
                  },
                  title: const Text('كسب النقاط عند الشراء المباشر من الشريك'),
                  subtitle: const Text('لعمليات الشراء المسجلة مباشرة عند الشريك، خارج طلبات المتجر. كل 100 ل.س جديدة مؤهلة تضيف نقطة. يبدأ من التفعيل دون أثر رجعي.'),
                  secondary: const Icon(Icons.handshake_outlined),
                ),
                SwitchListTile.adaptive(
                  value: storePurchaseEnabled,
                  onChanged: saving || !isSuperAdmin ? null : (value) {
                    if (value && !canEnableStore) {
                      setState(() => error = 'لا يمكن تفعيل نقاط المتجر قبل اجتياز بوابة تسليم الطلب.');
                      return;
                    }
                    setState(() => storePurchaseEnabled = value);
                  },
                  title: const Text('كسب النقاط من طلبات المتجر'),
                  subtitle: Text(canEnableStore
                      ? 'يشمل طلبات منتجات الشركاء داخل التطبيق. تُضاف النقاط بعد تأكيد التسليم: 100 ل.س جديدة = نقطة، بعد الخصم ودون رسوم التوصيل أو الجزء المدفوع بالنقاط. الباقي يُرحّل.'
                      : 'متوقف: بوابة إثبات التسليم غير جاهزة.'),
                  secondary: Icon(
                    canEnableStore ? Icons.verified_outlined : Icons.lock_outline,
                  ),
                ),
                SwitchListTile.adaptive(
                  value: redemptionEnabled,
                  onChanged: saving || !isSuperAdmin ? null : (value) {
                    if (value && !canEnableRedemption) {
                      setState(() => error = 'أضف منتج مكافأة منشوراً ومتوفر المخزون قبل تفعيل الاستبدال.');
                      return;
                    }
                    setState(() => redemptionEnabled = value);
                  },
                  title: const Text('الاستبدال من متجر النقاط'),
                  subtitle: Text(canEnableRedemption
                      ? 'يصرف الزبون رصيده لشراء مكافآت متجر النقاط. النقطة تساوي 1 ل.س جديدة؛ مثلًا 100 نقطة = 100 ل.س. المتاح: $rewardProducts منتجًا.'
                      : 'متوقف: لا يوجد منتج مكافأة جاهز.'),
                  secondary: Icon(
                    canEnableRedemption ? Icons.redeem_outlined : Icons.lock_outline,
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: saving || !isSuperAdmin ? null : saveRollout,
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: const Text('حفظ إعدادات الكسب والاستبدال'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 18),

        ],
      ),
    );
  }


}



class _MiniFundingMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _MiniFundingMetric({required this.label, required this.value, this.highlight = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: highlight ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08) : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 5),
            Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          ],
        ),
      );
}

class _Card extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final bool collapsed;
  const _Card({required this.title, required this.subtitle, required this.child, this.collapsed = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AdminPalette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AdminFocusScope.of(context) == AdminFocus.pointsStore
            ? AdminPalette.gold.withValues(alpha: .55)
            : AdminPalette.forest.withValues(alpha: .08)),
      ),
      child: collapsed
          ? ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AdminPalette.forest)),
              subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
              children: [child],
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AdminPalette.forest)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 12, color: AdminPalette.muted, height: 1.5)),
                const SizedBox(height: 14),
                child,
              ]),
            ),
    );
  }
}

class PointsOperationsScreen extends StatefulWidget {
  const PointsOperationsScreen({super.key, required this.repository, this.section = 'all'});
  final AdminRepository repository;
  final String section;
  @override
  State<PointsOperationsScreen> createState() => _PointsOperationsScreenState();
}

class _PointsOperationsScreenState extends State<PointsOperationsScreen> {
  late Future<Map<String, dynamic>> overview;
  @override
  void initState() {
    super.initState();
    overview = widget.repository.pointsOverview();
  }
  Future<void> refresh() async {
    final next = widget.repository.pointsOverview();
    setState(() => overview = next);
    try { await next; } catch (_) { /* FutureBuilder presents the failure. */ }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(switch(widget.section) {'funding'=>'مساهمة الشركاء', 'sources'=>'مصادر النقاط', _=>'ملخص إصدار واستبدال النقاط'}), actions: [
      IconButton(tooltip: 'تحديث', onPressed: refresh, icon: const Icon(Icons.sync)),
    ]),
    body: FutureBuilder<Map<String, dynamic>>(
      future: overview,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('تعذر تحميل عمليات النقاط.'),
            TextButton(onPressed: refresh, child: const Text('إعادة المحاولة')),
          ]));
        }
        final data = snapshot.data!;
        final stats = mapOf(data['stats']);
        final sources = mapList(data['sources']);
        final funding = mapOf(data['funding']);
        final fundingStats = mapOf(funding['stats']);
        final fundingPartners = mapList(funding['partners']);
        return RefreshIndicator(onRefresh: refresh, child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
          Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Row(children:[const Icon(Icons.star_rounded,color:AdminPalette.emerald),const SizedBox(width:8),
              Expanded(child:Text('${number(stats['outstanding_points'])} نقطة في أرصدة الأعضاء',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:18)))]),
            const SizedBox(height:8),const Text('كل 100 ل.س جديدة = نقطة واحدة · قيمة الاستبدال: 1 ل.س جديدة للنقطة.'),
          ]))),
          if (widget.section == 'all' || widget.section == 'funding') _Card(
            collapsed: false,
            title: 'مساهمة الشركاء · 1%',
            subtitle: 'تبدأ الحسبة من تاريخ تفعيل النظام الجديد، بدون أي مطالبة رجعية.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _MiniFundingMetric(label: 'مبيعات مؤهلة', value: money(fundingStats['partner_eligible_sales_syp']))),
                    const SizedBox(width: 8),
                    Expanded(child: _MiniFundingMetric(label: 'مستحق النقاط', value: money(fundingStats['partner_funding_syp']), highlight: true)),
                  ],
                ),
                const SizedBox(height: 12),
                if (fundingPartners.isEmpty)
                  const Text('لا توجد مساهمات على الشركاء بعد تفعيل قاعدة 1%.', style: TextStyle(fontSize: 12))
                else
                  ...fundingPartners.map((row) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(child: Icon(Icons.handshake_outlined, size: 18)),
                    title: Text(s(row['partner_name'], 'شريك'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('مبيعات مؤهلة ${money(row['eligible_sales_syp'])} · ${number(row['points'])} نقطة'),
                    trailing: Text(money(row['funding_syp']), style: const TextStyle(fontWeight: FontWeight.w900)),
                  )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (widget.section == 'all' || widget.section == 'summary') _Card(collapsed:false,title:'ملخص النقاط',subtitle:'إجماليات البيانات المحمّلة',child:Column(children:[
            ListTile(title:const Text('النقاط الصادرة'),trailing:Text(number(stats['issued_points']))),
            ListTile(title:const Text('النقاط المصروفة'),trailing:Text(number(stats['redeemed_points']))),
            ListTile(title:const Text('الأعضاء الفعالون'),trailing:Text(number(stats['active_members']))),
          ])),
          const SizedBox(height:12),
          if (widget.section == 'all' || widget.section == 'sources') _Card(
            collapsed: false,
            title: 'مصادر النقاط الحالية',
            subtitle: 'توزيع النقاط الصادرة حسب سبب الكسب.',
            child: sources.isEmpty
                ? const Text('لا توجد حركات نقاط حتى الآن.')
                : Column(children: sources.map((row) => ListTile(
                    dense: true,
                    leading: const CircleAvatar(child: Icon(Icons.stars_outlined, size: 18)),
                    title: Text(_sourceLabel('${row['source']}')),
                    trailing: Text(number(row['points']), style: const TextStyle(fontWeight: FontWeight.w900)),
                  )).toList()),
          ),

          ],
        ));
      },
    ),
  );
  String _sourceLabel(String value) => switch (value) {
    'PARTNER_PURCHASE' => 'عمليات الشركاء',
    'STORE_PURCHASE' => 'مشتريات المتجر',
    'STORE_REDEEM' => 'استبدال متجر',
    'DAILY_LOGIN' => 'دخول يومي',
    'BONUS_CAMPAIGN' => 'حملات Bonus',
    'MISSION_REWARD' => 'مكافآت المهمات',
    'ECONOMY_V2_ROUNDING' => 'حفظ الرصيد عند الانتقال إلى V2',
    _ => value,
  };
}
