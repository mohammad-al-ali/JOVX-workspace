import '../../../core/widgets/jovx_brand_panel.dart';
import 'package:flutter/material.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../data/savings_repository.dart';
import '../domain/savings_models.dart';
import '../../../core/design/jovx_spacing.dart';

/// Same currency label as Home and the savings card.
const _currency = 'ل.س';

class SavingsScreen extends StatefulWidget {
  final JovxController? controller;

  const SavingsScreen({
    super.key,
    this.controller,
  });

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  final SavingsRepository repository = SavingsRepository();

  SavingsSnapshot? snapshot;
  bool loading = true;
  bool refreshing = false;
  String error = '';
  _SavingsFilter filter = _SavingsFilter.all;

  @override
  void initState() {
    super.initState();

    widget.controller?.addListener(_controllerChanged);
    load();
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_controllerChanged);
    super.dispose();
  }

  void _controllerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> load({bool refresh = false}) async {
    if (refresh) {
      refreshing = true;
    } else {
      loading = true;
    }

    error = '';
    if (mounted) setState(() {});

    try {
      final controller = widget.controller;
      if (controller != null) {
        snapshot = await controller.refreshSavings(force: refresh);
        if (snapshot == null) {
          error = controller.savingsError.isNotEmpty
              ? controller.savingsError
              : 'تعذر تحميل سجل التوفير.';
        }
      } else {
        snapshot = await repository.load();
      }
    } on JovxApiException catch (e) {
      error = savingsErrorText(e);
    } catch (_) {
      error = 'تعذر تحميل سجل التوفير.';
    } finally {
      loading = false;
      refreshing = false;
      if (mounted) setState(() {});
    }
  }

  List<SavingsTransaction> get visibleRows {
    final rows =
        snapshot?.rows ?? const <SavingsTransaction>[];

    return switch (filter) {
      _SavingsFilter.partners =>
        rows.where((row) => row.isPartner).toList(),
      _SavingsFilter.store =>
        rows.where((row) => row.isStore).toList(),
      _SavingsFilter.all => rows,
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = snapshot;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل التوفير'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed:
                refreshing ? null : () => load(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Padding(
              padding: EdgeInsets.all(JovxSpacing.md),
              child: Column(
                children: [
                  JovxSkeletonBar(height: 184, radius: 26),
                  SizedBox(height: 14),
                  JovxSkeletonBar(height: 90, radius: 20),
                  SizedBox(height: 12),
                  JovxSkeletonBar(height: 132, radius: 20),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => load(refresh: true),
              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  32,
                ),
                children: [
                  if (error.isNotEmpty) ...[
                    _errorCard(),
                    const SizedBox(height: 12),
                  ],
                  if (data != null) ...[
                    _valueHero(data),
                    const SizedBox(height: 14),
                    _monthPulse(data),
                    const SizedBox(height: 14),
                    if (widget.controller?.member?.cardPrice
                        case final price?)
                      _membershipRecovery(data, price),
                    if (data.ranking.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionHeader(
                        'أعلى شريك توفيرًا',
                        'ترتيب الشركاء حسب التوفير المؤكد',
                        Icons.insights_outlined,
                      ),
                      const SizedBox(height: 10),
                      _partnerRanking(data.ranking),
                    ],
                    const SizedBox(height: 24),
                    _sectionHeader(
                      'سجل التوفير',
                      data.summary.reversedCount > 0
                          ? '${data.summary.confirmedCount} عملية موفرة · ${data.summary.reversedCount} معكوسة'
                          : '${data.summary.confirmedCount} عملية موفرة',
                      Icons.receipt_long_outlined,
                    ),
                    const SizedBox(height: 10),
                    _filters(),
                    const SizedBox(height: 10),
                    if (visibleRows.isEmpty)
                      _emptyHistory()
                    else
                      ...visibleRows.map(
                        _transactionCard,
                      ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _valueHero(SavingsSnapshot data) {
    return JovxBrandPanel(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  data.isFamily
                      ? 'توفيرك أنت مع JOVX'
                      : data.walletShared
                          ? 'إجمالي توفير العائلة'
                          : 'إجمالي توفيرك مع JOVX',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: JovxColors.mintSoft,
                  borderRadius:
                      BorderRadius.circular(
                    JovxRadii.pill,
                  ),
                ),
                child: const Text(
                  'قيمة حقيقية',
                  style: TextStyle(
                    color: JovxColors.evergreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_money(data.totalSavings)} $_currency',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 42,
              height: 1.08,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.9,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.isFamily
                ? 'هذا هو التوفير الناتج عن استخدام بطاقتك أنت، ويضاف مباشرة إلى محفظة العائلة.'
                : data.walletShared
                    ? 'يشمل توفير البطاقة الأساسية وكل البطاقات العائلية المرتبطة بها.'
                    : 'هذا هو الفرق بين السعر الذي كان ممكن تدفعه والسعر الذي دفعته كعضو.',
            style: const TextStyle(
              color: JovxColors.lightGray,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (data.isFamily) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(JovxRadii.sm),
              ),
              child: Row(
                children: [
                  const Icon(Icons.family_restroom_rounded, color: JovxColors.warmAccent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'إجمالي توفير العائلة: ${_money(data.familyTotalSavings)} $_currency',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (data.summary.partnerSavingsSyp > 0 ||
              data.summary.storeSavingsSyp > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(JovxRadii.sm),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'الشركاء\n${_money(data.summary.partnerSavingsSyp)} $_currency',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: JovxColors.mintSoft,
                        fontSize: 11,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: Colors.white.withValues(alpha: .18),
                  ),
                  Expanded(
                    child: Text(
                      'المتجر\n${_money(data.summary.storeSavingsSyp)} $_currency',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: JovxColors.mintSoft,
                        fontSize: 11,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ] else
            const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _heroMetric(
                  'عمليات موفرة',
                  _number(
                    data.summary.confirmedCount,
                  ),
                  Icons.verified_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _heroMetric(
                  'القيمة قبل الخصم',
                  '${_money(data.summary.grossTotalSyp)} $_currency',
                  Icons.payments_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _heroMetric(
                  'أيام متبقية',
                  _number(widget.controller?.member?.daysRemaining ?? data.daysRemaining),
                  Icons.calendar_today_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMetric(
    String label,
    String value,
    IconData icon,
  ) {
    return Container(
      constraints:
          const BoxConstraints(minHeight: 82),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .10),
        borderRadius:
            BorderRadius.circular(JovxRadii.md),
      ),
      child: Column(
        mainAxisAlignment:
            MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: JovxColors.warmAccent,
            size: 18,
          ),
          const SizedBox(height: 5),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9.5,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _monthPulse(SavingsSnapshot data) {
    final month = data.summary.monthSavingsSyp;
    final entries = data.summary.monthTransactions;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: JovxColors.warmSoft,
                borderRadius: BorderRadius.circular(
                  JovxRadii.md,
                ),
              ),
              child: const Icon(
                Icons.calendar_month_outlined,
                color: JovxColors.warning,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Text(
                    'هذا الشهر',
                    style: TextStyle(
                      color: JovxColors.evergreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    month > 0
                        ? 'وفّرت ${_money(month)} $_currency عبر $entries عملية.'
                        : 'أول عملية هذا الشهر رح تبدأ قصتك الجديدة بالتوفير.',
                    style: const TextStyle(
                      color: JovxColors.gray,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _membershipRecovery(
    SavingsSnapshot data,
    int membershipPrice,
  ) {
    final ratio = data.totalSavings / membershipPrice;

    final progress =
        ratio.clamp(0.0, 1.0).toDouble();
    final percent =
        (ratio * 100).clamp(0, 9999);
    final times = ratio.clamp(0, 999).toDouble();
    final remaining =
        (membershipPrice - data.totalSavings)
            .clamp(0, membershipPrice)
            .toInt();
    final recovered = ratio >= 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: recovered
                        ? JovxColors.mintSoft
                        : JovxColors.warmSoft,
                    borderRadius:
                        BorderRadius.circular(
                      JovxRadii.sm,
                    ),
                  ),
                  child: Icon(
                    recovered
                        ? Icons.verified_outlined
                        : Icons
                            .workspace_premium_outlined,
                    color: recovered
                        ? JovxColors.success
                        : JovxColors.warning,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'استرجاع قيمة العضوية',
                    style: TextStyle(
                      color: JovxColors.evergreen,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  recovered
                      ? '${times.toStringAsFixed(1)}× قيمة العضوية'
                      : '${percent.toStringAsFixed(percent % 1 == 0 ? 0 : 1)}%',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: JovxColors.emerald,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            ClipRRect(
              borderRadius:
                  BorderRadius.circular(
                JovxRadii.pill,
              ),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor:
                    JovxColors.mintSoft,
                valueColor:
                    const AlwaysStoppedAnimation(
                  JovxColors.warmAccent,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              recovered
                  ? 'وفّرت ما يعادل ${times.toStringAsFixed(1)} مرات قيمة عضويتك. كل توفير جديد صار مكسبًا إضافيًا.'
                  : 'باقي ${_money(remaining)} $_currency وتكون استرجعت كامل قيمة عضويتك.',
              style: const TextStyle(
                color: JovxColors.ink,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _partnerRanking(
    List<SavingsPartnerRank> ranking,
  ) {
    final rows = ranking.where((row) => row.savingsSyp > 0).take(5).toList();

    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: List.generate(
            rows.length,
            (index) {
              final row = rows[index];
              final top = index == 0;

              return Padding(
                padding: EdgeInsets.only(
                  bottom:
                      index == rows.length - 1
                          ? 0
                          : 13,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: top
                            ? JovxColors.warmAccent
                            : JovxColors.mintSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: top
                              ? JovxColors.evergreen
                              : JovxColors.emerald,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            row.partnerName.isEmpty
                                ? 'شريك JOVX'
                                : row.partnerName,
                            style: const TextStyle(
                              color:
                                  JovxColors.evergreen,
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${row.transactions} عملية موفرة مؤكدة',
                            style:
                                Theme.of(context)
                                    .textTheme
                                    .bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${_money(row.savingsSyp)} $_currency',
                      style: const TextStyle(
                        color: JovxColors.emerald,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: JovxColors.mintSoft,
            borderRadius:
                BorderRadius.circular(
              JovxRadii.sm,
            ),
          ),
          child: Icon(
            icon,
            color: JovxColors.emerald,
            size: 20,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: JovxColors.evergreen,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: JovxColors.gray,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filters() {
    return SegmentedButton<_SavingsFilter>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: _SavingsFilter.all,
          label: Text('الكل'),
        ),
        ButtonSegment(
          value: _SavingsFilter.partners,
          label: Text('الشركاء'),
        ),
        ButtonSegment(
          value: _SavingsFilter.store,
          label: Text('المتجر'),
        ),
      ],
      selected: {filter},
      onSelectionChanged: (value) {
        setState(() => filter = value.first);
      },
    );
  }

  Widget _transactionCard(
    SavingsTransaction row,
  ) {
    final reversed = row.isReversed;
    final sourceColor = reversed
        ? JovxColors.error
        : row.isStore
            ? JovxColors.emerald
            : JovxColors.success;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showDetails(row),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sourceColor.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(JovxRadii.sm),
                ),
                child: Icon(
                  reversed
                      ? Icons.undo
                      : row.isStore
                          ? Icons.shopping_bag_outlined
                          : Icons.receipt_long_outlined,
                  color: sourceColor,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.partnerName,
                            style: const TextStyle(
                              color: JovxColors.evergreen,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _statusPill(
                          reversed
                              ? 'معكوسة'
                              : row.isStore
                                  ? 'المتجر'
                                  : 'شريك',
                          sourceColor,
                        ),
                      ],
                    ),
                    if (row.isStore && row.reference.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'طلب ${row.reference}',
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ] else if (row.branchName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        row.branchName,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _amountBox(
                            row.isStore ? 'قبل الخصم' : 'الفاتورة',
                            '${_money(row.grossSyp)} $_currency',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _amountBox(
                            reversed ? 'التوفير الملغى' : 'وفّرت',
                            '${_money(row.discountSyp)} $_currency',
                            emphasize: !reversed,
                          ),
                        ),
                      ],
                    ),
                    if (row.confirmedAt != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _dateTime(row.confirmedAt!),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_left,
                color: JovxColors.emerald,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _amountBox(
    String label,
    String amount, {
    bool emphasize = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: emphasize
            ? JovxColors.warmSoft
            : JovxColors.softWhite,
        borderRadius:
            BorderRadius.circular(
          JovxRadii.sm,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .bodySmall,
          ),
          const SizedBox(height: 2),
          Text(
            amount,
            style: TextStyle(
              color: emphasize
                  ? JovxColors.warning
                  : JovxColors.evergreen,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill(
    String text,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius:
            BorderRadius.circular(
          JovxRadii.pill,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _showDetails(
    SavingsTransaction row,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  row.partnerName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: JovxColors.evergreen,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (row.isStore && row.reference.isNotEmpty)
                  Text(
                    'طلب ${row.reference}',
                    textDirection: TextDirection.ltr,
                  )
                else if (row.branchName.isNotEmpty)
                  Text(row.branchName),
                const SizedBox(height: 18),
                _detailRow(
                  row.isStore ? 'القيمة قبل الخصم' : 'قيمة الفاتورة',
                  '${_money(row.grossSyp)} $_currency',
                ),
                _detailRow(
                  row.isStore ? 'التوفير' : 'قيمة الخصم',
                  '${_money(row.discountSyp)} $_currency',
                ),
                _detailRow(
                  row.isStore ? 'سعر العضو للمنتجات' : 'الصافي بعد الخصم',
                  '${_money(row.netSyp)} $_currency',
                ),
                if (row.isStore && row.deliverySyp > 0)
                  _detailRow(
                    'رسوم التوصيل',
                    '${_money(row.deliverySyp)} $_currency',
                  ),
                if (row.isStore && row.paidTotalSyp > 0)
                  _detailRow(
                    'إجمالي الطلب',
                    '${_money(row.paidTotalSyp)} $_currency',
                  ),
                _detailRow(
                  'المصدر',
                  row.isStore ? 'متجر JOVX' : 'شريك JOVX',
                ),
                _detailRow(
                  'الحالة',
                  row.isReversed ? 'عملية معكوسة' : 'توفير مؤكد',
                ),
                if (row.confirmedAt != null)
                  _detailRow(
                    'تاريخ العملية',
                    _dateTime(row.confirmedAt!),
                  ),
                if (row.reversedAt != null)
                  _detailRow(
                    'تاريخ العكس',
                    _dateTime(row.reversedAt!),
                  ),
                const SizedBox(height: 8),
                Text(
                  row.isStore && row.reference.isNotEmpty
                      ? 'مرجع الطلب: ${row.reference}'
                      : 'رقم العملية: ${row.id}',
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(
    String label,
    String value,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 6,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(
              color: JovxColors.evergreen,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyHistory() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(JovxSpacing.lg),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              color: JovxColors.emerald,
              size: 42,
            ),
            SizedBox(height: 8),
            Text(
              'لا توجد عمليات ضمن هذا التصنيف',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: JovxColors.evergreen,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off,
              color: JovxColors.error,
              size: 34,
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: load,
              icon: const Icon(
                Icons.refresh,
              ),
              label:
                  const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}

enum _SavingsFilter {
  all,
  partners,
  store,
}

String _number(int value) {
  final negative = value < 0;
  final s = value.abs().toString();
  final out = StringBuffer();

  for (var i = 0; i < s.length; i++) {
    if (i > 0 &&
        (s.length - i) % 3 == 0) {
      out.write(',');
    }
    out.write(s[i]);
  }

  return '${negative ? '-' : ''}$out';
}

String _money(int value) => JovxCurrency.formatSyp(value);

String _dateTime(DateTime date) {
  final day =
      date.day.toString().padLeft(2, '0');
  final month =
      date.month.toString().padLeft(2, '0');
  final hour =
      date.hour.toString().padLeft(2, '0');
  final minute =
      date.minute.toString().padLeft(2, '0');

  return '$day/$month/${date.year} $hour:$minute';
}
