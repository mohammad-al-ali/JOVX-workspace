import 'package:flutter/material.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_weekly_records.dart';

class RenewalReviewScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool embedded;
  final bool historyOnly;
  final String? membershipId;
  const RenewalReviewScreen({super.key, required this.repository, this.embedded = false, this.membershipId, this.historyOnly=false});
  @override
  State<RenewalReviewScreen> createState() => RenewalReviewScreenState();
}
class RenewalReviewScreenState extends State<RenewalReviewScreen> {
  List<Map<String, dynamic>> rows = [];
  bool loading = true, busy = false, hasMore = false;
  String error = '';
  String filter = 'pending';
  bool fetching = false;
  @override
  void initState() { super.initState(); filter = widget.historyOnly ? 'approved' : 'pending'; load(); }
  Future<void> load({bool more = false}) async {
    if (!mounted || busy || fetching) return;
    fetching = true;
    setState(() { loading = true; error = ''; });
    try {
      final data = await (widget.membershipId != null ? widget.repository.memberRenewals(widget.membershipId!, status: filter, offset: more ? rows.length : 0) : filter == 'pending' ? widget.repository.membershipRenewals(offset: more ? rows.length : 0) : widget.repository.membershipRenewalHistory(filter, offset: more ? rows.length : 0));
      if (!mounted) return;
      setState(() { rows = [if (more) ...rows, ...mapList(data['rows'])]; hasMore = data['has_more'] == true; });
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تحميل طلبات التجديد. حدّث الصفحة قبل اتخاذ إجراء.');
    } finally { fetching = false; if (mounted) setState(() => loading = false); }
  }
  Future<void> review(Map<String, dynamic> row, bool approve) async {
    if (busy || loading || error.isNotEmpty) return;
    setState(() => busy = true);
    final note = TextEditingController();
    bool paid = false;
    final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(approve ? 'اعتماد التجديد' : 'رفض طلب التجديد'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${s(row['member_name'])} · ${s(row['member_number'])}'),
          Text('قيمة الطلب: ${money(row['price_syp'])}'),
          Text('الانتهاء السابق: ${dateText(row['previous_expires_at'])}'),
          if (approve) ...[
            const Text('ستة أشهر إضافية مع حفظ الأيام المتبقية ورقم العضوية.'),
            Text('الانتهاء المتوقع عند الاعتماد: ${dateText(row['preview_expires_at'])}'),
            CheckboxListTile(value: paid, onChanged: (value) => setDialogState(() => paid = value == true),
              title: const Text('أؤكد تحصيل قيمة التجديد كاملة')),
          ],
          TextField(controller: note, maxLength: 500, onChanged: (_) => setDialogState(() {}),
            decoration: InputDecoration(labelText: approve ? 'مرجع التحصيل أو ملاحظة (اختياري)' : 'سبب الرفض')),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')),
          FilledButton(onPressed: (approve ? paid : note.text.trim().length >= 3) ? () => Navigator.pop(context, true) : null,
            child: Text(approve ? 'تأكيد التحصيل والتجديد' : 'رفض الطلب'))],
      ),
    ));
    final text = note.text.trim();
    // Controller is disposed after the dialog's exit animation.
    Future<void>.delayed(const Duration(milliseconds: 350), note.dispose);
    if (!mounted) return;
    if (ok != true) { setState(() => busy = false); return; }
    try {
      await widget.repository.reviewMembershipRenewal(s(row['id']), approve: approve, paymentConfirmed: paid, note: text);
      if (mounted) showAdminSnack(context, approve ? 'تم اعتماد التجديد.' : 'تم رفض الطلب.');
    } on AdminApiException catch (e) {
      if (mounted) setState(() => error = adminErrorText(e));
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تأكيد النتيجة. حدّث الطلبات قبل إعادة المحاولة.');
    } finally { if (mounted) setState(() => busy = false); }
    if (mounted && error.isEmpty) await load();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.embedded ? null : AppBar(title: Text(widget.membershipId == null ? 'طلبات تجديد العضوية' : 'تجديد هذا العضو'), actions: [IconButton(
      tooltip: 'تحديث', onPressed: busy || loading ? null : () => load(), icon: const Icon(Icons.refresh))]),
    body: RefreshIndicator(onRefresh: () => load(), child: ListView(padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(), children: [
      const Text('التجديد يضيف مدة مدفوعة. فك الإيقاف إجراء منفصل لا يضيف أيامًا.'),
      Wrap(spacing: 8, children: [
        for (final entry in {if(!widget.historyOnly)'pending': 'معلّقة', if(widget.historyOnly)'approved': 'معتمدة', if(widget.historyOnly)'rejected': 'مرفوضة'}.entries)
          ChoiceChip(label: Text(entry.value), selected: filter == entry.key, onSelected: busy || loading ? null : (_) {
            setState(() { filter = entry.key; rows = []; hasMore = false; });
            load();
          }),
      ]),
      if (error.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(error))),
      if (loading) const LinearProgressIndicator(),
      if (!loading && rows.isEmpty && error.isEmpty) const EmptyState('لا توجد طلبات تجديد في هذه الحالة.'),
      AdminWeeklyRecords(grouped: widget.historyOnly, rows: rows, storageKey: 'renewals-$filter',
        dateFields: const ['reviewed_at', 'requested_at', 'created_at'], needsAction: (row) => filter == 'pending',
        recordBuilder: (row) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s(row['member_name']), style: Theme.of(context).textTheme.titleMedium),
        Text(s(row['member_number'])), Text('القيمة: ${money(row['price_syp'])}'),
        Text('الانتهاء قبل الطلب: ${dateText(row['previous_expires_at'])}'),
        if (filter == 'approved') Text('الانتهاء المعتمد: ${dateText(row['new_expires_at'])}'),
        if (filter == 'rejected') Text('سبب الرفض: ${s(row['review_note'])}'),
        if (filter == 'pending') Wrap(spacing: 8, children: [
          FilledButton(onPressed: busy || loading || error.isNotEmpty ? null : () => review(row, true), child: const Text('تحصيل وتجديد')),
          TextButton(onPressed: busy || loading || error.isNotEmpty ? null : () => review(row, false), child: const Text('رفض')),
        ]),
      ])))),
      if (hasMore) TextButton(onPressed: busy || loading ? null : () => load(more: true), child: const Text('تحميل المزيد')),
    ])),
  );
}
