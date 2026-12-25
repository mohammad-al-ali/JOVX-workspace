import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/admin_utils.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/admin_load_problem.dart';
import '../../widgets/admin_weekly_records.dart';
import '../renewal_requests/domain/renewal_request.dart';
import '../renewal_requests/presentation/renewal_request_providers.dart';
import '../renewal_requests/presentation/renewal_request_strings.dart';
import '../renewal_requests/presentation/renewal_review_controller.dart';

/// Staff review the renewal requests members send: collect, then approve
/// (the server renews the member's plan) or reject with a reason.
class RenewalReviewScreen extends StatefulWidget {
  /// Tests pass their own; otherwise the Spring repository from the scope.
  final RenewalRequestRepository? requests;
  final bool embedded;
  final bool historyOnly;
  /// Keeps one member's requests.
  final String? memberNumber;
  const RenewalReviewScreen({super.key, this.requests, this.embedded = false, this.memberNumber, this.historyOnly = false});
  @override
  State<RenewalReviewScreen> createState() => RenewalReviewScreenState();
}

class RenewalReviewScreenState extends State<RenewalReviewScreen> {
  late final RenewalReviewController controller = RenewalReviewController(
    widget.requests ?? ProviderScope.containerOf(context, listen: false).read(renewalRequestRepositoryProvider),
    memberNumber: widget.memberNumber,
    historyOnly: widget.historyOnly,
  )..addListener(_changed);

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  void _changed() { if (mounted) setState(() {}); }

  @override
  void dispose() { controller.removeListener(_changed); controller.dispose(); super.dispose(); }

  /// Kept for parents that refresh the embedded list.
  Future<void> load() => controller.load();

  String price(RenewalRequestRow row) => '${moneyNumber(row.priceAmount)} ${row.currency}';

  Future<void> review(RenewalRequestRow row, bool approve) async {
    final c = controller;
    if (c.busy || c.loading) return;
    final note = TextEditingController();
    var paid = false;
    RenewalPaymentMethod? method;
    final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(approve ? RenewalRequestStrings.approveTitle : RenewalRequestStrings.rejectTitle),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${row.memberName} · ${row.memberNumber}'),
          Text(RenewalRequestStrings.plan(row.planName, row.durationMonths)),
          Text(RenewalRequestStrings.price(price(row))),
          Text(RenewalRequestStrings.previousEnd(dateText(row.previousExpiresAt))),
          if (approve) ...[
            const Text(RenewalRequestStrings.keepsDays),
            Text(RenewalRequestStrings.previewEnd(dateText(row.previewExpiresAt))),
            const SizedBox(height: 8),
            const Text(RenewalRequestStrings.method),
            Wrap(spacing: 8, children: [
              for (final m in RenewalPaymentMethod.values)
                ChoiceChip(key: Key('renewal-method-${m.name}'), label: Text(RenewalRequestStrings.methodName(m)),
                  selected: method == m, onSelected: (_) => setDialogState(() => method = m)),
            ]),
            CheckboxListTile(value: paid, onChanged: (value) => setDialogState(() => paid = value == true),
              title: const Text(RenewalRequestStrings.paidConfirm)),
          ],
          TextField(controller: note, maxLength: 500, onChanged: (_) => setDialogState(() {}),
            decoration: InputDecoration(labelText: approve ? RenewalRequestStrings.reference : RenewalRequestStrings.reason)),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(RenewalRequestStrings.back)),
          FilledButton(onPressed: (approve ? paid && method != null : note.text.trim().length >= 3) ? () => Navigator.pop(context, true) : null,
            child: Text(approve ? RenewalRequestStrings.confirmApprove : RenewalRequestStrings.confirmReject))],
      ),
    ));
    final text = note.text.trim();
    // Controller is disposed after the dialog's exit animation.
    Future<void>.delayed(const Duration(milliseconds: 350), note.dispose);
    if (!mounted || ok != true) return;
    final done = await c.review(row, approve: approve, method: method, note: text);
    if (done && mounted) showAdminSnack(context, approve ? RenewalRequestStrings.approvedDone : RenewalRequestStrings.rejectedDone);
  }

  Widget record(RenewalRequestRow row) {
    final c = controller;
    final actionable = !c.busy && !c.loading && c.error.isEmpty;
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(row.memberName, style: Theme.of(context).textTheme.titleMedium),
      Text(row.memberNumber),
      if (row.memberPhone.isNotEmpty) Text(row.memberPhone, textDirection: TextDirection.ltr),
      Text(RenewalRequestStrings.plan(row.planName, row.durationMonths)),
      Text(RenewalRequestStrings.price(price(row))),
      Text(RenewalRequestStrings.previousEnd(dateText(row.previousExpiresAt))),
      if (row.status == RenewalRequestStatus.approved) ...[
        Text(RenewalRequestStrings.approvedEnd(dateText(row.newExpiresAt))),
        if (row.paymentMethod != null)
          Text(RenewalRequestStrings.collected(RenewalRequestStrings.methodName(row.paymentMethod!), row.reviewNote)),
      ],
      if (row.status == RenewalRequestStatus.rejected) Text(RenewalRequestStrings.reasonLine(row.reviewNote)),
      if (row.reviewedByName.isNotEmpty) Text(RenewalRequestStrings.reviewer(row.reviewedByName)),
      if (row.status == RenewalRequestStatus.pending) Wrap(spacing: 8, children: [
        FilledButton(onPressed: actionable ? () => review(row, true) : null, child: const Text(RenewalRequestStrings.approve)),
        TextButton(onPressed: actionable ? () => review(row, false) : null, child: const Text(RenewalRequestStrings.reject)),
      ]),
    ])));
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final filters = widget.historyOnly
        ? {RenewalRequestStatus.approved: RenewalRequestStrings.approved, RenewalRequestStatus.rejected: RenewalRequestStrings.rejected}
        : widget.memberNumber != null
            ? {RenewalRequestStatus.pending: RenewalRequestStrings.pending, RenewalRequestStatus.approved: RenewalRequestStrings.approved,
                RenewalRequestStatus.rejected: RenewalRequestStrings.rejected}
            : {RenewalRequestStatus.pending: RenewalRequestStrings.pending};
    final byId = {for (final row in c.rows) row.id: row};
    return Scaffold(
      appBar: widget.embedded ? null : AppBar(
        title: Text(widget.memberNumber == null ? RenewalRequestStrings.title : RenewalRequestStrings.memberTitle),
        actions: [IconButton(tooltip: RenewalRequestStrings.refresh, onPressed: c.busy || c.loading ? null : c.load,
          icon: const Icon(Icons.refresh))]),
      body: RefreshIndicator(onRefresh: c.load, child: ListView(padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(), children: [
        Text(RenewalRequestStrings.intro, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        // One choice is no choice.
        if (filters.length > 1) Wrap(spacing: 8, children: [
          for (final entry in filters.entries)
            ChoiceChip(label: Text(entry.value), selected: c.status == entry.key,
              onSelected: c.busy || c.loading ? null : (_) => c.show(entry.key)),
        ]),
        if (c.error.isNotEmpty && c.rows.isEmpty)
          AdminLoadProblem(message: c.error, onRetry: c.busy || c.loading ? null : c.load)
        else if (c.error.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(c.error))),
        if (c.loading) const LinearProgressIndicator(),
        if (!c.loading && c.rows.isEmpty && c.error.isEmpty) const EmptyState(RenewalRequestStrings.empty),
        AdminWeeklyRecords(grouped: widget.historyOnly, storageKey: 'renewals-${c.status.name}',
          rows: [for (final row in c.rows) {
            'id': row.id,
            'requested_at': row.requestedAt?.toIso8601String(),
            'reviewed_at': row.reviewedAt?.toIso8601String(),
          }],
          dateFields: const ['reviewed_at', 'requested_at'],
          needsAction: (_) => c.status == RenewalRequestStatus.pending,
          recordBuilder: (map) => record(byId[map['id']]!)),
        if (c.hasMore) TextButton(onPressed: c.busy || c.loading ? null : () => c.load(more: true),
          child: const Text(RenewalRequestStrings.loadMore)),
      ])),
    );
  }
}
