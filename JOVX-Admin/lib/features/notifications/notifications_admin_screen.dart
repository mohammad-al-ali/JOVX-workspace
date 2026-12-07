import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_weekly_records.dart';

class NotificationsAdminScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool historyOnly;

  const NotificationsAdminScreen({super.key, required this.repository, this.historyOnly = false});

  @override
  State<NotificationsAdminScreen> createState() => _NotificationsAdminScreenState();
}

class _NotificationsAdminScreenState extends State<NotificationsAdminScreen> {
  final campaignSearch = TextEditingController();
  Map<String, dynamic>? data;
  bool loading = true;
  String busyId = '';
  String error = '';
  String campaignFilter = 'all';

  List<Map<String, dynamic>> get campaigns =>
      (data?['campaigns'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  List<Map<String, dynamic>> get visibleCampaigns {
    final query = campaignSearch.text.trim().toLowerCase();
    return campaigns.where((campaign) {
      final status = s(campaign['status']).toLowerCase();
      if (!widget.historyOnly && const {'completed','cancelled','sent','failed'}.contains(status)) return false;
      final matchesFilter = switch (campaignFilter) {
        'active' => const {'active', 'sending'}.contains(status),
        'pending' => const {'draft', 'scheduled'}.contains(status),
        'completed' => const {'completed', 'cancelled'}.contains(status),
        _ => true,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return [campaign['name'], campaign['title'], campaign['body']]
          .any((value) => s(value).toLowerCase().contains(query));
    }).toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    campaignSearch.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      data = await widget.repository.notificationsOverview();
    } catch (_) {
      error = 'تعذر تحميل حملات الإشعارات.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _create() async {
    final result = await showModalBottomSheet<_NotificationDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NotificationComposer(repository: widget.repository),
    );
    if (result == null || !mounted) return;
    final confirmed = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('تأكيد إرسال الإشعار'),content:Text('${result.title}\n${result.body}\n\nالجمهور: ${_audienceName(result.audienceType)}\nالمحددون: ${(result.audience['user_ids'] as List? ?? result.audience['partner_ids'] as List? ?? []).length}'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تأكيد'))]));
    if(confirmed!=true||!mounted)return;
    String createdId = '';
    try {
      setState(() => busyId = 'create');
      final created = await widget.repository.createNotificationCampaign(
        name: result.name,
        title: result.title,
        body: result.body,
        category: result.category,
        audienceType: result.audienceType,
        audience: result.audience,
        actionType: result.actionType,
        actionValue: result.actionValue,
        priority: result.priority,
        scheduledAt: result.scheduledAt,
      );
      final campaign = Map<String, dynamic>.from(created['campaign'] as Map? ?? const {});
      final id = s(campaign['id']);
      createdId = id;
      if (result.sendNow && id.isNotEmpty) {
        await widget.repository.dispatchNotificationCampaign(id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.sendNow ? 'تم إنشاء الحملة وتجهيزها للإرسال.' : 'تم حفظ الحملة وجدولتها.')),
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(createdId.isEmpty ? 'تعذر التأكد من إنشاء الحملة. راجع القائمة قبل تكرار الإنشاء.' : 'الحملة محفوظة. تعذر تأكيد الإرسال؛ أعد الإرسال من الحملة نفسها.')),
        );
      }
    } finally {
      if (mounted) {setState(() => busyId = ''); await _load();}
    }
  }

  Future<void> _dispatch(Map<String, dynamic> c) async {
    final id = s(c['id']);
    if (id.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('إرسال الحملة؟'),
        content: Text('سيتم إنشاء الإشعار للمستلمين المؤهلين وفق تفضيلاتهم.\n\n${s(c['title'])}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إرسال')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      setState(() => busyId = id);
      final result = await widget.repository.dispatchNotificationCampaign(id);
      if (!mounted) return;
      final eligible = i(result['eligible']).toInt();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تجهيز الحملة لـ $eligible مستلم مؤهل.')),
      );
      await _load();
    } catch (_) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر تأكيد الإرسال. يمكنك إعادة محاولة الحملة نفسها دون تكرار إشعاراتها.')));
    } finally {
      if (mounted) setState(() => busyId = '');
    }
  }

  Future<void> _cancel(Map<String, dynamic> c) async {
    final id = s(c['id']);
    if (id.isEmpty) return;
    try {
      setState(() => busyId = id);
      await widget.repository.cancelNotificationCampaign(id);
      await _load();
    } finally {
      if (mounted) setState(() => busyId = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = visibleCampaigns;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.historyOnly ? 'سجل الإشعارات' : 'الإشعارات والحملات'),
        actions: [IconButton(onPressed: loading ? null : _load, icon: const Icon(Icons.refresh))],
      ),
      floatingActionButton: widget.historyOnly ? null : FloatingActionButton.extended(
        onPressed: busyId.isNotEmpty ? null : _create,
        icon: const Icon(Icons.add_alert_outlined),
        label: const Text('حملة جديدة'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
          children: [
            const AdminHero(
              eyebrow: 'JOVX ENGAGEMENT',
              title: 'إشعارات تقود إلى فعل',
              subtitle: 'أنشئ حملة، حدّد الجمهور والوجهة، ثم راقب الفتح والنقر والتحويل.',
              icon: Icons.notifications_active_outlined,
              badge: 'Push + Inbox + Analytics',
            ),
            const SizedBox(height: 18),
            if (loading)
              const Center(child: Padding(padding: EdgeInsets.all(42), child: CircularProgressIndicator()))
            else if (error.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Text(error),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
                    ],
                  ),
                ),
              )
            else ...[
              _metrics(),
              const SizedBox(height: 18),
              AdminSectionHeader(
                title: 'الحملات',
                subtitle: '${visible.length} من ${campaigns.length} حملة',
              ),
              const SizedBox(height: 10),
              TextField(
                controller: campaignSearch,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم الحملة أو محتواها...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: campaignSearch.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'مسح البحث',
                          onPressed: () {
                            campaignSearch.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              AdminFilterStrip(
                children: {
                  'all': 'الكل',
                  'active': 'نشطة',
                  'pending': 'مسودة أو مجدولة',
                  if(widget.historyOnly) 'completed': 'مكتملة',
                }.entries.map((entry) {
                  return ChoiceChip(
                    label: Text(entry.value),
                    selected: campaignFilter == entry.key,
                    onSelected: (_) =>
                        setState(() => campaignFilter = entry.key),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              if (campaigns.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Column(
                      children: [
                        Icon(Icons.notifications_none, size: 46),
                        SizedBox(height: 10),
                        Text('لا توجد حملات بعد', style: TextStyle(fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                )
              else if (visible.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'لا توجد حملات مطابقة للبحث والفلتر.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else if (!widget.historyOnly) ...visible.map(_campaignCard)
              else
                AdminWeeklyRecords(rows: visible, storageKey: 'notifications',
                  dateFields: const ['sent_at', 'created_at'],
                  needsAction: (row) => const {'draft', 'scheduled'}.contains(row['status']),
                  recordBuilder: _campaignCard),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metrics() {
    var sent = 0, opened = 0, clicked = 0, converted = 0;
    for (final c in campaigns) {
      final m = Map<String, dynamic>.from(c['metrics'] as Map? ?? const {});
      sent += i(m['sent']).toInt();
      opened += i(m['opened']).toInt();
      clicked += i(m['clicked']).toInt();
      converted += i(m['converted']).toInt();
    }
    return Row(
      children: [
        Expanded(child: _metric('أُرسلت', sent, Icons.send_outlined)),
        const SizedBox(width: 8),
        Expanded(child: _metric('فُتحت', opened, Icons.visibility_outlined)),
        const SizedBox(width: 8),
        Expanded(child: _metric('نقرات', clicked, Icons.touch_app_outlined)),
        const SizedBox(width: 8),
        Expanded(child: _metric('تحويلات', converted, Icons.check_circle_outline)),
      ],
    );
  }

  Widget _metric(String label, int value, IconData icon) => Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Icon(icon, color: AdminPalette.emerald),
              const SizedBox(height: 6),
              Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              Text(label, style: const TextStyle(fontSize: 11, color: AdminPalette.muted)),
            ],
          ),
        ),
      );

  Widget _campaignCard(Map<String, dynamic> c) {
    final id = s(c['id']);
    final status = s(c['status']);
    final metrics = Map<String, dynamic>.from(c['metrics'] as Map? ?? const {});
    final busy = busyId == id;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(s(c['title']), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                AdminStatusChip(status),
              ],
            ),
            const SizedBox(height: 5),
            Text(s(c['body']), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminPalette.muted)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _pill(_categoryName(s(c['category']))),
                _pill(_audienceName(s(c['audience_type']))),
                _pill(_actionName(s(c['action_type']))),
                if (s(c['priority']) == 'high' || s(c['priority']) == 'critical') _pill('أولوية عالية'),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(child: Text('إرسال ${i(metrics['sent']).toInt()} • فتح ${i(metrics['opened']).toInt()} • نقر ${i(metrics['clicked']).toInt()}')),
                if (busy)
                  const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                else if (status == 'draft' || status == 'scheduled') ...[
                  TextButton(onPressed: () => _cancel(c), child: const Text('إلغاء')),
                  FilledButton.icon(onPressed: () => _dispatch(c), icon: const Icon(Icons.send, size: 18), label: const Text('إرسال')),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: AdminPalette.greenSoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AdminPalette.forest)),
      );
}

class _NotificationDraft {
  final String name;
  final String title;
  final String body;
  final String category;
  final String audienceType;
  final Map<String, dynamic> audience;
  final String actionType;
  final String actionValue;
  final String priority;
  final bool sendNow;
  final DateTime? scheduledAt;

  const _NotificationDraft({
    required this.name,
    required this.title,
    required this.body,
    required this.category,
    required this.audienceType,
    required this.audience,
    required this.actionType,
    required this.actionValue,
    required this.priority,
    required this.sendNow,
    this.scheduledAt,
  });
}

class _NotificationComposer extends StatefulWidget {
  final AdminRepository repository;

  const _NotificationComposer({required this.repository});

  @override
  State<_NotificationComposer> createState() => _NotificationComposerState();
}

class _NotificationComposerState extends State<_NotificationComposer> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final title = TextEditingController();
  final body = TextEditingController();
  final actionValue = TextEditingController();
  String actionValueLabel = '';
  final selectedRecipients = <String,String>{};
  String category = 'general';
  String audienceType = 'all';
  String actionType = 'home';
  String priority = 'normal';
  bool sendNow = true;
  DateTime? scheduledAt;

  @override
  void dispose() {
    name.dispose();
    title.dispose();
    body.dispose();
    actionValue.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(formKey.currentState?.validate() ?? false)) return;
    if (!sendNow && (scheduledAt == null || !scheduledAt!.isAfter(DateTime.now()))) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختر موعداً مستقبلياً صالحاً للإرسال.')));
      return;
    }
    if (const {'partner', 'product', 'support'}.contains(actionType) &&
        actionValue.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر وجهة الإشعار أولاً.')),
      );
      return;
    }
    if (['member_group','partner_group'].contains(audienceType) && selectedRecipients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختر مستلماً واحداً على الأقل.'))); return;
    }
    final audience = audienceType == 'member_group' ? {'user_ids': selectedRecipients.keys.toList()} : audienceType == 'partner_group' ? {'partner_ids': selectedRecipients.keys.toList()} : <String,dynamic>{};
    Navigator.pop(
      context,
      _NotificationDraft(
        name: name.text.trim().isEmpty ? title.text.trim() : name.text.trim(),
        title: title.text.trim(),
        body: body.text.trim(),
        category: category,
        audienceType: audienceType,
        audience: audience,
        actionType: actionType,
        actionValue: actionValue.text.trim(),
        priority: priority,
        sendNow: sendNow,
        scheduledAt: sendNow ? null : scheduledAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 18, 16, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('حملة إشعار جديدة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                const Text('اكتب قيمة واضحة للمستخدم وحدد أين يجب أن يصل بعد الضغط.', style: TextStyle(color: AdminPalette.muted)),
                const SizedBox(height: 16),
                TextFormField(controller: name, decoration: const InputDecoration(labelText: 'اسم داخلي للحملة')),
                const SizedBox(height: 10),
                TextFormField(controller: title, decoration: const InputDecoration(labelText: 'عنوان الإشعار'), validator: (v) => (v ?? '').trim().isEmpty ? 'العنوان مطلوب' : null),
                const SizedBox(height: 10),
                TextFormField(controller: body, decoration: const InputDecoration(labelText: 'نص الإشعار'), minLines: 2, maxLines: 4, validator: (v) => (v ?? '').trim().isEmpty ? 'النص مطلوب' : null),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'الفئة'),
                  items: const {
                    'offers': 'العروض', 'partners': 'الشركاء', 'prizes': 'الجوائز', 'store': 'المتجر',
                    'membership': 'العضوية', 'savings': 'التوفير', 'orders': 'الطلبات', 'support': 'الدعم', 'account': 'الحساب', 'general': 'عام'
                  }.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                  onChanged: (v) => setState(() => category = v ?? category),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: audienceType,
                  decoration: const InputDecoration(labelText: 'الجمهور'),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('جميع الزبائن')),
                    DropdownMenuItem(value: 'member_group', child: Text('زبون أو مجموعة زبائن')),
                    DropdownMenuItem(value: 'partner_group', child: Text('شريك أو مجموعة شركاء')),
                    DropdownMenuItem(value: 'all_partners', child: Text('جميع الشركاء')),
                    DropdownMenuItem(value: 'everyone', child: Text('جميع الزبائن والشركاء')),
                  ],
                  onChanged: (v) => setState(() {audienceType=v ?? 'all'; selectedRecipients.clear(); sendNow=true; scheduledAt=null;}),
                ),
                if (['member_group','partner_group'].contains(audienceType)) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(icon: const Icon(Icons.person_add_alt_1), label: const Text('إضافة مستلم'), onPressed: () async {
                    final row=await showModalBottomSheet<Map<String,dynamic>>(context:context,isScrollControlled:true,builder:(_)=>audienceType=='partner_group' ? _NotificationPartnerPicker(repository:widget.repository) : _NotificationMemberPicker(repository:widget.repository));
                    if(row==null||!mounted)return;
                    final partner=audienceType=='partner_group'; final id=s(partner?row['id']:row['user_id']);
                    if(id.isEmpty)return;
                    setState(()=>selectedRecipients[id]=partner?s(row['name']):s(mapOf(row['profile'])['full_name'],'زبون'));
                  }),
                  Text('المحددون: ${selectedRecipients.length}'),
                  Wrap(spacing:6,children:selectedRecipients.entries.map((e)=>InputChip(label:Text(e.value),onDeleted:()=>setState(()=>selectedRecipients.remove(e.key)))).toList()),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: actionType,
                  decoration: const InputDecoration(labelText: 'الوجهة عند الضغط'),
                  // No order destination: the member app's old Store orders page is
                  // retired (owner, 2026-12-08). _actionName still names it
                  // for notifications sent before.
                  items: const {
                    'home': 'الرئيسية', 'partner': 'شريك', 'offer': 'عرض/شريك', 'product': 'منتج',
                    'prize': 'الجوائز', 'membership': 'العضوية', 'store': 'المتجر', 'support': 'الدعم', 'none': 'بدون وجهة'
                  }.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                  onChanged: (v) => setState(() {
                    actionType = v ?? 'home';
                    actionValue.clear();
                    actionValueLabel = '';
                  }),
                ),
                if (const {'partner', 'offer', 'product', 'support'}.contains(actionType)) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final result = await showModalBottomSheet<Map<String, String>>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => _NotificationDestinationPicker(
                          repository: widget.repository,
                          actionType: actionType,
                        ),
                      );
                      if (result == null || !mounted) return;
                      setState(() {
                        actionValue.text = result['value'] ?? '';
                        actionValueLabel = result['label'] ?? '';
                      });
                    },
                    icon: const Icon(Icons.link_outlined),
                    label: Text(
                      actionValue.text.isEmpty
                          ? _destinationPickerLabel(actionType)
                          : actionValueLabel,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (actionValue.text.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        'اختر الوجهة التي سيفتحها الإشعار.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'الأولوية'),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('منخفضة')),
                    DropdownMenuItem(value: 'normal', child: Text('عادية')),
                    DropdownMenuItem(value: 'high', child: Text('عالية')),
                    DropdownMenuItem(value: 'critical', child: Text('حرجة')),
                  ],
                  onChanged: (v) => setState(() => priority = v ?? 'normal'),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إرسال الآن'),
                  subtitle: Text(sendNow ? 'ستُرسل الحملة بعد الإنشاء مباشرة.' : (scheduledAt == null ? 'اختر تاريخ ووقت الإرسال.' : 'مجدولة: ${scheduledAt!.toLocal()}')),
                  value: sendNow,
                  onChanged: (v) => setState(() { sendNow = v; if (v) scheduledAt = null; }),
                ),
                if (!sendNow) ...[
                  OutlinedButton.icon(
                    icon: const Icon(Icons.schedule),
                    label: Text(scheduledAt == null ? 'اختيار تاريخ ووقت' : 'تغيير موعد الإرسال'),
                    onPressed: () async {
                      final now = DateTime.now();
                      final date = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)), initialDate: scheduledAt ?? now);
                      if (date == null || !context.mounted) return;
                      final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(scheduledAt ?? now.add(const Duration(hours: 1))));
                      if (time == null || !mounted) return;
                      setState(() => scheduledAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                FilledButton.icon(onPressed: _submit, icon: const Icon(Icons.send_outlined), label: Text(sendNow ? 'إنشاء وإرسال' : 'حفظ وجدولة')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}



class _NotificationDestinationPicker extends StatefulWidget {
  final AdminRepository repository;
  final String actionType;

  const _NotificationDestinationPicker({
    required this.repository,
    required this.actionType,
  });

  @override
  State<_NotificationDestinationPicker> createState() =>
      _NotificationDestinationPickerState();
}

class _NotificationDestinationPickerState
    extends State<_NotificationDestinationPicker> {
  List<Map<String, dynamic>> rows = const [];
  bool loading = true;
  String error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      Map<String, dynamic> data;
      switch (widget.actionType) {
        case 'partner':
        case 'offer':
          data = await widget.repository.partners();
          rows = mapList(data['rows'])
              .where((r) => s(r['status']) == 'active')
              .toList(growable: false);
          break;
        case 'product':
          data = await widget.repository.store();
          rows = mapList(data['products'])
              .where((r) =>
                  s(r['status']) == 'published' &&
                  s(r['public_code']).isNotEmpty)
              .toList(growable: false);
          break;
        case 'support':
          data = await widget.repository.support();
          rows = mapList(data['rows']);
          break;
        default:
          rows = const [];
      }
    } catch (_) {
      error = 'تعذر تحميل الوجهات.';
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Map<String, String> _result(Map<String, dynamic> row) {
    switch (widget.actionType) {
      case 'partner':
      case 'offer':
        return {
          'value': s(row['id']),
          'label': s(row['name'], 'شريك JOVX'),
        };
      case 'product':
        return {
          'value': s(row['public_code']),
          'label': '${s(row['name'], 'منتج')} · ${s(row['seller_name'])}',
        };
      case 'support':
        final member = mapOf(row['member']);
        return {
          'value': s(row['id']),
          'label':
              '${s(row['subject'], 'تذكرة دعم')} · ${s(member['full_name'], s(member['member_number']))}',
        };
      default:
        return const {'value': '', 'label': ''};
    }
  }

  String _title(Map<String, dynamic> row) {
    switch (widget.actionType) {
      case 'partner':
      case 'offer':
        return s(row['name'], 'شريك JOVX');
      case 'product':
        return s(row['name'], 'منتج');
      case 'support':
        return s(row['subject'], 'تذكرة دعم');
      default:
        return 'وجهة';
    }
  }

  String _subtitle(Map<String, dynamic> row) {
    switch (widget.actionType) {
      case 'partner':
      case 'offer':
        final branches = mapList(row['branches']);
        return branches.isEmpty
            ? s(row['slug'])
            : branches.map((b) => s(b['city'], s(b['name']))).where((x) => x.isNotEmpty).join(' · ');
      case 'product':
        return '${s(row['seller_name'])} · ${s(row['public_code'])}';
      case 'support':
        final member = mapOf(row['member']);
        return '${s(member['full_name'])} · ${s(member['member_number'])} · ${s(row['status'])}';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _destinationPickerLabel(widget.actionType),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error.isNotEmpty
                      ? Center(child: Text(error))
                      : rows.isEmpty
                          ? const Center(child: Text('لا توجد وجهات متاحة.'))
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
                              itemCount: rows.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final row = rows[index];
                                return ListTile(
                                  leading: CircleAvatar(
                                    child: Icon(
                                      widget.actionType == 'product'
                                          ? Icons.inventory_2_outlined
                                          : widget.actionType == 'support'
                                              ? Icons.support_agent
                                              : Icons.storefront_outlined,
                                    ),
                                  ),
                                  title: Text(
                                    _title(row),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  subtitle: Text(_subtitle(row)),
                                  onTap: () =>
                                      Navigator.pop(context, _result(row)),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

String _destinationPickerLabel(String actionType) => switch (actionType) {
      'partner' => 'اختر الشريك',
      'offer' => 'اختر الشريك المرتبط بالعرض (اختياري)',
      'product' => 'اختر المنتج',
      'support' => 'اختر تذكرة الدعم',
      _ => 'اختر الوجهة',
    };

class _NotificationMemberPicker extends StatefulWidget {
  final AdminRepository repository;

  const _NotificationMemberPicker({required this.repository});

  @override
  State<_NotificationMemberPicker> createState() => _NotificationMemberPickerState();
}

class _NotificationMemberPickerState extends State<_NotificationMemberPicker> {
  final search = TextEditingController();
  List<Map<String, dynamic>> rows = const [];
  bool loading = true;
  String error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final data = await widget.repository.members(search.text);
      rows = mapList(data['rows'])
          .where((row) => s(row['status']) == 'active' && s(row['user_id']).isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      error = 'تعذر تحميل الأعضاء.';
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .78,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'اختر عضو JOVX',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: 'الاسم، الهاتف أو JVX',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: _load,
                    icon: const Icon(Icons.arrow_forward),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : rows.isEmpty
                      ? const Center(child: Text('لا توجد نتائج مطابقة.'))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
                          itemCount: rows.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            final profile = mapOf(row['profile']);
                            return ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                              title: Text(
                                s(profile['full_name'], 'عضو JOVX'),
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              subtitle: Text(
                                '${s(row['member_number'])} · ${s(profile['phone'])}',
                                textDirection: TextDirection.ltr,
                              ),
                              onTap: () => Navigator.pop(context, row),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

String _categoryName(String v) => const {
  'offers': 'العروض', 'partners': 'الشركاء', 'prizes': 'الجوائز', 'store': 'المتجر',
  'membership': 'العضوية', 'savings': 'التوفير', 'orders': 'الطلبات', 'support': 'الدعم', 'account': 'الحساب'
}[v] ?? 'عام';
String _audienceName(String v) => const {'user':'زبون محدد','member_group':'زبائن محددون','partner_group':'شركاء محددون','all_partners':'جميع الشركاء','everyone':'جميع الزبائن والشركاء','all':'جميع الزبائن','members':'جميع الزبائن'}[v] ?? v;
String _actionName(String v) => const {
  'partner': 'شريك', 'offer': 'عرض', 'product': 'منتج', 'order': 'طلب', 'prize': 'جائزة',
  'membership': 'العضوية', 'store': 'المتجر', 'support': 'الدعم', 'home': 'الرئيسية', 'none': 'بدون وجهة'
}[v] ?? v;

class _NotificationPartnerPicker extends StatefulWidget {
  final AdminRepository repository;
  const _NotificationPartnerPicker({required this.repository});
  @override State<_NotificationPartnerPicker> createState()=>_NotificationPartnerPickerState();
}
class _NotificationPartnerPickerState extends State<_NotificationPartnerPicker> {
  final rows=<Map<String,dynamic>>[]; bool busy=false,more=true; String error='',query='';
  @override void initState(){super.initState();load();}
  Future<void> load() async {
    if(busy)return;setState((){busy=true;error='';});
    try{final data=await widget.repository.notificationPartners(rows.length);if(!mounted)return;setState((){rows.addAll(mapList(data['rows']));more=data['has_more']==true;});}
    catch(_){if(mounted)setState(()=>error='تعذر تحميل الشركاء. أعد المحاولة.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>SafeArea(child:SizedBox(height:MediaQuery.sizeOf(context).height*.75,child:Column(children:[
    const Padding(padding:EdgeInsets.all(16),child:Text('اختر الشريك',style:TextStyle(fontSize:20,fontWeight:FontWeight.w700))),
    Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(decoration:const InputDecoration(labelText:'بحث في الشركاء المحمّلين'),onChanged:(v)=>setState(()=>query=v.trim()))),
    if(error.isNotEmpty)Text(error),
    Expanded(child:ListView(children:[for(final row in rows.where((r)=>s(r['name']).contains(query)))ListTile(title:Text(s(row['name'])),onTap:()=>Navigator.pop(context,row)),if(busy)const Center(child:CircularProgressIndicator()),if(!busy&&(more||error.isNotEmpty))TextButton(onPressed:load,child:const Text('تحميل المزيد'))])),
  ])));
}
