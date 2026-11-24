
import 'package:flutter/material.dart';
import 'renewal_review_screen.dart';

import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_weekly_records.dart';

class MembershipReviewScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool embedded;
  final bool historyOnly;

  const MembershipReviewScreen({
    super.key,
    required this.repository,
    this.embedded = false,
    this.historyOnly = false,
  });

  @override
  State<MembershipReviewScreen> createState() =>
      MembershipReviewScreenState();
}

class MembershipReviewScreenState
    extends State<MembershipReviewScreen> {
  String status = 'pending';
  Map<String, dynamic> data = const {};
  bool loading = true, busy = false;
  String errorText = '';
  int revision = 0;

  Future<void> load() async {
    if (!mounted) return;
    final request = ++revision;
    setState(() { loading = true; errorText = ''; });
    try {
      final fresh = await widget.repository.membershipApplications(
        status: status,
      );
      if (!mounted || request != revision) return;
      data = fresh;
    } on AdminApiException catch (error) {
      if (mounted && request == revision) errorText = adminErrorText(error);
    } finally {
      if (mounted && request == revision) setState(() => loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    status = widget.historyOnly ? 'approved' : 'pending';
    load();
  }

  Future<void> approve(Map<String, dynamic> row) async {
    if (busy || loading || errorText.isNotEmpty) return;
    setState(() => busy = true);
    try { await _approve(row); } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> reject(Map<String, dynamic> row) async {
    if (busy || loading || errorText.isNotEmpty) return;
    setState(() => busy = true);
    try { await _reject(row); } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> _approve(
    Map<String, dynamic> row,
  ) async {
    final ok = await confirmAdmin(
      context,
      title: row['request_type'] == 'card_access' ? 'الموافقة على دخول الزبون؟' : 'تفعيل العضوية؟',
      body:
          row['request_type'] == 'card_access'
              ? 'سيُسمح لـ ${s(row['member_name'], 'الزبون')} بإكمال الدخول بالبطاقة التي مسحها. لا يلزم إدخال البطاقة مرة أخرى.'
              : 'سيتم قبول طلب ${s(row['member_name'], 'العضو')} وتفعيل العضوية.',
      confirm: 'موافقة وتفعيل',
    );

    if (!ok) return;

    try {
      await widget.repository
          .approveMembershipApplication(row);
      if (mounted) {
        showAdminSnack(context, 'تم قبول الطلب.');
      }
      await load();
    } on AdminApiException catch (error) {
      if (mounted) {
        showAdminSnack(
          context,
          adminErrorText(error),
          error: true,
        );
      }
    }
  }

  Future<void> _reject(
    Map<String, dynamic> row,
  ) async {
    final note = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('رفض الطلب'),
        content: TextField(
          controller: note,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'سبب الرفض',
            hintText:
                'يظهر السبب ضمن سجل الطلب.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text('رفض'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await widget.repository
          .rejectMembershipApplication(
        s(row['id']),
        note.text,
      );
      if (mounted) {
        showAdminSnack(context, 'تم رفض الطلب.');
      }
      await load();
    } on AdminApiException catch (error) {
      if (mounted) {
        showAdminSnack(
          context,
          adminErrorText(error),
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = mapList(data['rows']);

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(
        title: const Text('طلبات العضوية'),
        actions: [TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => RenewalReviewScreen(repository: widget.repository))), child: const Text('طلبات التجديد'))],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: AdminFilterStrip(
              children: {
                if(!widget.historyOnly) 'pending': 'بانتظار المراجعة',
                if(widget.historyOnly) 'approved': 'مقبولة',
                if(widget.historyOnly) 'rejected': 'مرفوضة',
              }.entries.map((entry) {
                return ChoiceChip(
                  label: Text(entry.value),
                  selected: status == entry.key,
                  onSelected: busy ? null : (_) {
                    if (status == entry.key) return;
                    setState(() { status = entry.key; data = {}; });
                    load();
                  },
                );
              }).toList(),
            ),
          ),
          if (errorText.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
            Expanded(child: Text(errorText)), TextButton(onPressed: loading ? null : load, child: const Text('إعادة المحاولة')),
          ])),
          Expanded(
            child: loading
                ? const Center(
                    child:
                        CircularProgressIndicator(),
                  )
                : RefreshIndicator(
                    onRefresh: load,
                    child: rows.isEmpty
                        ? ListView(
                            children: [
                              EmptyState(
                                errorText.isEmpty ? 'لا توجد طلبات بهذه الحالة.' : 'تعذر تحميل الطلبات',
                              ),
                            ],
                          )
                        : AdminWeeklyList(grouped: widget.historyOnly, 
                            rows: rows, storageKey: 'membership-applications',
                            dateFields: const ['created_at', 'submitted_at'],
                            needsAction: (row) => row['status'] == 'pending',

                            padding:
                                const EdgeInsets.fromLTRB(
                              16,
                              10,
                              16,
                              32,
                            ),

                            itemBuilder:
                                (context, index) {
                              final row = rows[index];
                              final pending =
                                  s(row['status']) ==
                                      'pending';

                              return Card(
                                margin:
                                    const EdgeInsets.only(
                                  bottom: 10,
                                ),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.all(
                                    15,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment
                                            .stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              s(
                                                row[
                                                    'member_name'],
                                                'عضو',
                                              ),
                                              style:
                                                  const TextStyle(
                                                fontWeight:
                                                    FontWeight
                                                        .w900,
                                                fontSize:
                                                    17,
                                              ),
                                            ),
                                          ),
                                          AdminStatusChip(
                                            s(
                                              row['status'],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(
                                          height: 6),
                                      Text(
                                        '${s(row['phone'], 'بدون هاتف')} · ${s(row['plan_code'], 'platinum')}',
                                      ),
                                      if (row['request_type'] == 'card_access') ...[
                                        const Text('طلب دخول ببطاقة مسحها الزبون'),
                                        Text('مرجع البطاقة: ${s(row['card_fingerprint'])}'),
                                      ],
                                      Text(
                                        'تقديم: ${dateTimeText(row['submitted_at'] ?? row['created_at'])}',
                                      ),
                                      if (s(
                                        row['review_note'],
                                      ).isNotEmpty)
                                        Padding(
                                          padding:
                                              const EdgeInsets
                                                  .only(
                                            top: 6,
                                          ),
                                          child: Text(
                                            'الملاحظة: ${s(row['review_note'])}',
                                          ),
                                        ),
                                      if (pending) ...[
                                        const SizedBox(
                                          height: 12,
                                        ),
                                        Row(
                                          children: [
                                            Expanded(
                                              child:
                                                  FilledButton
                                                      .icon(
                                                onPressed: busy || loading || errorText.isNotEmpty ? null :
                                                    () =>
                                                        approve(
                                                  row,
                                                ),
                                                icon:
                                                    const Icon(
                                                  Icons
                                                      .check_circle_outline,
                                                ),
                                                label:
                                                    const Text(
                                                  'موافقة',
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: 8,
                                            ),
                                            Expanded(
                                              child:
                                                  OutlinedButton
                                                      .icon(
                                                onPressed: busy || loading || errorText.isNotEmpty ? null :
                                                    () =>
                                                        reject(
                                                  row,
                                                ),
                                                icon:
                                                    const Icon(
                                                  Icons
                                                      .cancel_outlined,
                                                ),
                                                label:
                                                    const Text(
                                                  'رفض',
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
