import 'package:flutter/material.dart';
import '../../core/network/admin_api.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../core/utils/admin_week.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_weekly_records.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_load_problem.dart';
import 'oversight_v2_model.dart';
import 'records_model.dart';

class RecordRegisterScreen extends StatefulWidget {
  const RecordRegisterScreen({
    super.key,
    required this.repository,
    required this.kind,
    this.initialStatus = 'pending',
  });
  final AdminRepository repository;
  final RecordKind kind;
  final String initialStatus;
  @override
  State<RecordRegisterScreen> createState() => RecordRegisterScreenState();
}

class RecordRegisterScreenState extends State<RecordRegisterScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> rows = [];
  String week = 'all', filter = 'all', error = '';
  bool loading = true;
  int revision = 0;
  String? loadedStatus;
  DateTime? updatedAt;
  List<Map<String, dynamic>> get visible => selectRecords(
    rows,
    kind: widget.kind,
    query: search.text,
    week: week,
    filter: filter,
  );
  Map<String, String> get filters => switch (widget.kind) {
    RecordKind.transactions => const {
      'all': 'الكل',
      'confirmed': 'المؤكدة',
      'reversed': 'المعكوسة',
    },
    RecordKind.audit => const {
      'all': 'الكل',
      'members': 'العضوية',
      'commerce': 'المتجر',
      'system': 'النظام',
    },
    RecordKind.deletions => const {
      'pending': 'معلقة',
      'processing': 'قيد المعالجة',
      'completed': 'مكتملة',
      'all': 'الكل',
    },
  };
  @override
  void initState() {
    super.initState();
    if (widget.kind == RecordKind.deletions) {
      filter = filters.containsKey(widget.initialStatus)
          ? widget.initialStatus
          : 'pending';
    }
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    if (!loading) await load();
  }

  Future<void> load() async {
    if (!mounted) return;
    final epoch = ++revision, requestedStatus = filter;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final data = await switch (widget.kind) {
        RecordKind.transactions => widget.repository.transactions(),
        RecordKind.audit => widget.repository.audit(),
        RecordKind.deletions => widget.repository.accountDeletions(
          status: requestedStatus,
        ),
      };
      if (!mounted || epoch != revision) return;
      rows = mapList(data['rows']);
      loadedStatus = requestedStatus;
      updatedAt = DateTime.now();
    } catch (e) {
      if (!mounted || epoch != revision) return;
      error = e is AdminApiException
          ? adminErrorText(e)
          : 'تعذر تحميل السجل. حاول مجددًا.';
      // A failed status change must not display rows from the preceding status.
      if (widget.kind == RecordKind.deletions &&
          loadedStatus != requestedStatus) {
        rows = [];
      }
    } finally {
      if (mounted && epoch == revision) setState(() => loading = false);
    }
  }

  void clearFilters() {
    search.clear();
    week = 'all';
    if (widget.kind == RecordKind.deletions && filter != 'all') {
      filter = 'all';
      load();
    } else {
      setState(() => filter = 'all');
    }
  }

  void changeFilter(String value) {
    if (value == filter) return;
    setState(() => filter = value);
    if (widget.kind == RecordKind.deletions) load();
  }

  @override
  Widget build(BuildContext context) {
    final shown = visible;
    final weeks = <String, String>{
      'all': 'كل الأسابيع',
      AdminWeek.date(AdminWeek.current()): 'الأسبوع الحالي',
      for (final group in groupAdminWeeks(
        rows,
        dateFields: recordDateFields(widget.kind),
      ))
        group.id: group.start == null
            ? 'بلا تاريخ'
            : group.start == AdminWeek.current()
            ? 'الأسبوع الحالي'
            : 'أسبوع ${group.id}',
    };
    if (!weeks.containsKey(week)) {
      weeks[week] = week == 'undated' ? 'بلا تاريخ' : 'أسبوع $week';
    }
    final hasFilter =
        search.text.isNotEmpty || week != 'all' || filter != 'all';
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        key: PageStorageKey('register-${widget.kind.name}'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          TextField(
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: switch (widget.kind) {
                RecordKind.transactions => 'ابحث بعضو أو شريك أو رقم العملية',
                RecordKind.audit => 'ابحث بالإجراء أو المعرّف',
                RecordKind.deletions => 'ابحث بالاسم أو الهاتف أو رقم الطلب',
              },
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح البحث',
                      onPressed: () {
                        search.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey('week-$week'),
            initialValue: week,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'الأسبوع',
              prefixIcon: Icon(Icons.date_range_outlined),
            ),
            items: weeks.entries
                .map(
                  (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => week = value);
            },
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final e in filters.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: filter == e.key,
                      onSelected: (_) => changeFilter(e.key),
                    ),
                  ),
              ],
            ),
          ),
          if (hasFilter)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: clearFilters,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('مسح البحث والتصفية'),
              ),
            ),
          const SizedBox(height: 8),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            if (error.isNotEmpty && rows.isEmpty)
              AdminLoadProblem(message: error, onRetry: refresh)
            else if (error.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        error,
                        style: const TextStyle(color: AdminPalette.danger),
                      ),
                      const Text(
                          'البيانات الظاهرة من آخر تحميل ناجح وقد تكون قديمة.',
                        ),
                      TextButton.icon(
                        onPressed: refresh,
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.kind == RecordKind.transactions &&
                (rows.isNotEmpty || error.isEmpty))
              _totals(shown),
            if (widget.kind == RecordKind.deletions)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'للمراجعة والمتابعة. لا يتوفر حذف نهائي من هذه الشاشة.',
                ),
              ),
            if (shown.isEmpty && error.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  hasFilter
                      ? 'لا توجد نتائج مطابقة للبحث والتصفية.'
                      : 'لا توجد سجلات محمّلة.',
                  textAlign: TextAlign.center,
                ),
              ),
            if (shown.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '${shown.length} سجل مطابق · السبت إلى الجمعة · توقيت سوريا',
                  style: const TextStyle(color: AdminPalette.muted),
                ),
              ),
              AdminWeeklyRecords(
                rows: shown,
                dateFields: recordDateFields(widget.kind),
                storageKey:
                    'records-${widget.kind.name}-$week-$filter-${search.text}',
                needsAction: widget.kind == RecordKind.deletions
                    ? (row) => const {
                        'pending',
                        'requested',
                        'processing',
                      }.contains(row['status'])
                    : null,
                recordBuilder: _record,
              ),
            ],
          ],
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              title: const Text('نطاق السجل'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                const Text(
                  'البحث والإجماليات يخصان البيانات التي أعادها الخادم. قد لا تشمل كل العمليات أو كامل الأسبوع. هذه شاشة مراجعة ولا تسجّل اعتمادًا محاسبيًا للأسبوع.',
                ),
                if (updatedAt != null)
                  Text(
                    'آخر تحميل: ${recordTimeLabel({'created_at': updatedAt}, widget.kind)} · توقيت سوريا',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _totals(List<Map<String, dynamic>> shown) {
    final totals = transactionTotals(shown);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${totals.count} عملية مؤكدة ضمن المعروض',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                Text('القيمة: ${money(totals.gross)}'),
                Text('التوفير: ${money(totals.savings)}'),
                Text('الصافي: ${money(totals.net)}'),
              ],
            ),
            const Text(
              'تُستبعد العمليات المعكوسة والملغاة من الإجماليات.',
              style: TextStyle(color: AdminPalette.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _record(Map<String, dynamic> row) {
    final transaction = widget.kind == RecordKind.transactions;
    final audit = widget.kind == RecordKind.audit;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _details(row),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                transaction
                    ? '${s(row['member_name'], 'عضو')} ← ${s(row['partner_name'], 'شريك')}'
                    : audit
                    ? auditActionArabic(row['action'])
                    : s(row['member_name'], 'عضو'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              if (transaction)
                Text(
                  'قيمة ${money(row['gross_syp'])} · خصم ${money(row['discount_syp'])}',
                ),
              if (audit) Text(auditEntityArabic(row['entity_type'])),
              if (!audit) Text(s(row['member_number'], 'بدون رقم')),
              Text(
                recordTimeLabel(row, widget.kind),
                style: const TextStyle(color: AdminPalette.muted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!audit) _status(row),
                  if (transaction)
                    Text(
                      'الصافي ${money(row['net_syp'])}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  const Text(
                    'عرض التفاصيل',
                    style: TextStyle(
                      color: AdminPalette.forest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _status(Map<String, dynamic> row) {
    final status = s(row['status']);
    if (widget.kind == RecordKind.deletions) {
      return AdminStatusChip(
        status,
        label:
            const {
              'pending': 'معلقة',
              'requested': 'معلقة',
              'processing': 'قيد المعالجة',
              'completed': 'مكتملة',
            }[status] ??
            status,
      );
    }
    final reversed = filterTransactionRecords([
      row,
    ], filter: TransactionRecordFilter.reversed).isNotEmpty;
    return AdminStatusChip(
      reversed ? 'reversed' : status,
      label: reversed
          ? 'معكوسة'
          : status == 'confirmed'
          ? 'مؤكدة'
          : status == 'pending'
          ? 'غير مؤكدة'
          : null,
    );
  }

  Future<void> _details(Map<String, dynamic> row) async {
    final fields = switch (widget.kind) {
      RecordKind.transactions => {
        'العضو': s(row['member_name']),
        'رقم العضو': s(row['member_number']),
        'الشريك': s(row['partner_name']),
        'الفرع': s(row['branch_name']),
        'رقم العملية': s(row['id']),
        'القيمة': money(row['gross_syp']),
        'التوفير': money(row['discount_syp']),
        'الصافي': money(row['net_syp']),
        'سبب العكس': s(mapOf(row['reversal'])['reason']),
      },
      RecordKind.audit => {
        'الإجراء': auditActionArabic(row['action']),
        'نوع السجل': auditEntityArabic(row['entity_type']),
        'معرّف السجل': s(row['entity_id']),
        'منفذ الإجراء': s(row['actor_user_id']),
        'رمز الإجراء': s(row['action']),
      },
      RecordKind.deletions => {
        'العضو': s(row['member_name']),
        'رقم العضو': s(row['member_number']),
        'الهاتف': s(row['phone']),
        'رقم الطلب': s(row['request_ref']),
        'معرّف الطلب': s(row['id']),
      },
    };
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .65,
        maxChildSize: .9,
        minChildSize: .35,
        builder: (context, controller) => ListView(
          key: const ValueKey('record-details'),
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const Text(
              'تفاصيل السجل',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
            ),
            Text('${recordTimeLabel(row, widget.kind)} · توقيت سوريا'),
            if (widget.kind != RecordKind.audit)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _status(row),
              ),
            for (final e in fields.entries.where((e) => e.value.isNotEmpty))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.key,
                      style: const TextStyle(color: AdminPalette.muted),
                    ),
                    SelectableText(e.value),
                  ],
                ),
              ),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }
}
