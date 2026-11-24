import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import 'partner_visual.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_status_pill.dart';

class PartnerHistoryScreen extends StatefulWidget {
  final PartnerRepository repository;
  final PartnerDashboardData initialData;

  const PartnerHistoryScreen({
    super.key,
    required this.repository,
    required this.initialData,
  });

  @override
  State<PartnerHistoryScreen> createState() => _PartnerHistoryScreenState();
}

class _PartnerHistoryScreenState extends State<PartnerHistoryScreen> {
  late PartnerDashboardData data = widget.initialData;
  final search = TextEditingController();
  String query = '';
  String? reversingId;

  bool get canReverse => false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_reload);
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      final next = await widget.repository.dashboard(
        transactionLimit: 50,
      );
      if (mounted) setState(() => data = next);
    } catch (e) {
      if (!mounted) return;
      showJovxSnack(context, partnerErrorText(e));
    }
  }

  Future<void> _reverse(PartnerTransaction tx) async {
    if (!canReverse || reversingId != null || tx.isReversed) return;
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('عكس العملية'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'سيتم عكس أثر التوفير والنقاط. لا تستخدم هذا الخيار إلا لتصحيح عملية فعلية.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonController,
              minLines: 2,
              maxLines: 4,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'سبب العكس',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final clean = reasonController.text.trim();
              if (clean.length < 4) return;
              Navigator.pop(dialogContext, clean);
            },
            child: const Text('تأكيد العكس'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null) return;

    setState(() => reversingId = tx.id);
    try {
      await widget.repository.reverse(transactionId: tx.id, reason: reason);
      if (!mounted) return;
      showJovxSnack(context, 'تم عكس العملية وتحديث أثر التوفير والنقاط.');
      await _reload();
    } catch (e) {
      if (!mounted) return;
      showJovxSnack(context, partnerErrorText(e));
    } finally {
      if (mounted) setState(() => reversingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = data.me.recentTransactions;
    final normalized = query.trim().toLowerCase();
    final rows = all.where((tx) {
      if (normalized.isEmpty) return true;
      return '${tx.memberName} ${tx.memberNumber} ${tx.id}'
          .toLowerCase()
          .contains(normalized);
    }).toList(growable: false);
    final confirmed = all.where((tx) => !tx.isReversed);
    final gross = confirmed.fold<int>(0, (sum, tx) => sum + tx.grossSyp);
    final savings = confirmed.fold<int>(0, (sum, tx) => sum + tx.discountSyp);

    return Scaffold(
      appBar: AppBar(title: const Text('سجل العمليات')),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            const PartnerScreenIntro(
              eyebrow: 'TRANSACTIONS',
              title: 'سجل واضح لكل عملية',
              subtitle: 'ابحث وراجع عمليات الشراء المؤكدة وأسعارها.',
              icon: Icons.receipt_long_rounded,
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: .9,
              children: [
                PartnerMetricCard(label: 'العمليات', value: '${all.length}', icon: Icons.tag_rounded),
                PartnerMetricCard(label: 'الإجمالي', value: formatSyp(gross), icon: Icons.payments_outlined),
                PartnerMetricCard(label: 'الخصومات', value: formatSyp(savings), icon: Icons.account_balance_wallet_outlined, emphasis: true),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: search,
              onChanged: (value) => setState(() => query = value),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'ابحث برقم العملية أو العضو...',
              ),
            ),
            const SizedBox(height: 16),
            PartnerSectionTitle(
              title: 'العمليات',
              subtitle: normalized.isEmpty ? 'الأحدث أولًا' : '${rows.length} نتيجة مطابقة',
            ),
            const SizedBox(height: 10),
            if (rows.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(JovxSpacing.lg),
                  child: Column(
                    children: [
                      Icon(Icons.search_off_rounded, size: 42, color: JovxColors.gray),
                      SizedBox(height: 8),
                      Text('لا توجد عمليات مطابقة.', textAlign: TextAlign.center),
                    ],
                  ),
                ),
              )
            else
              ...rows.map(
                (tx) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(JovxSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: tx.isReversed ? JovxColors.errorSoft : JovxColors.successSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  tx.isReversed ? Icons.undo_rounded : Icons.check_rounded,
                                  color: tx.isReversed ? JovxColors.error : JovxColors.success,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(tx.memberName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    if (tx.memberNumber.isNotEmpty) Text(tx.memberNumber, style: Theme.of(context).textTheme.bodySmall),
                                  ],
                                ),
                              ),
                              JovxStatusPill(
                                label: tx.isReversed ? 'معكوسة' : formatDiscountBps(tx.discountBps),
                                kind: tx.isReversed ? JovxStatusKind.danger : JovxStatusKind.gold,
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          _HistoryMoneyRow(label: 'قيمة العملية', value: formatSyp(tx.grossSyp)),
                          _HistoryMoneyRow(label: 'توفير العضو', value: '- ${formatSyp(tx.discountSyp)}', gold: true),
                          _HistoryMoneyRow(label: 'المدفوع', value: formatSyp(tx.netSyp), strong: true),
                          const SizedBox(height: 8),
                          SelectableText(tx.id, style: Theme.of(context).textTheme.bodySmall),
                          if (canReverse && !tx.isReversed) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: reversingId == null ? () => _reverse(tx) : null,
                              icon: reversingId == tx.id
                                  ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.undo_rounded),
                              label: const Text('عكس العملية'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'العمليات المؤكدة محفوظة في السجل.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryMoneyRow extends StatelessWidget {
  const _HistoryMoneyRow({required this.label, required this.value, this.strong = false, this.gold = false});
  final String label;
  final String value;
  final bool strong;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: JovxColors.gray, fontWeight: FontWeight.w700))),
          Text(
            value,
            style: TextStyle(
              color: gold ? JovxColors.evergreen : JovxColors.ink,
              fontWeight: strong || gold ? FontWeight.w700 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
