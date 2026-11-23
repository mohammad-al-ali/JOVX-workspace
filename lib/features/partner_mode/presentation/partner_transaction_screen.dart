import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import 'partner_visual.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_status_pill.dart';

class PartnerTransactionScreen extends StatefulWidget {
  const PartnerTransactionScreen({
    super.key,
    required this.repository,
    required this.scanSession,
  });

  final PartnerRepository repository;
  final PartnerScanSession scanSession;

  @override
  State<PartnerTransactionScreen> createState() =>
      _PartnerTransactionScreenState();
}

class _PartnerTransactionScreenState extends State<PartnerTransactionScreen> {
  final _amountController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  PartnerQuote? _quote;
  PartnerTransactionReceipt? _receipt;
  late String _idempotencyKey;
  bool _quoting = false;
  bool _confirming = false;
  String? _error;
  bool _forceRescan = false;
  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _idempotencyKey = widget.repository.newIdempotencyKey();
    _amountController.addListener(_onAmountChanged);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _amountController
      ..removeListener(_onAmountChanged)
      ..dispose();
    super.dispose();
  }

  bool get _scanExpired =>
      widget.scanSession.expiresAt != null &&
      !_now.isBefore(widget.scanSession.expiresAt!);

  bool get _quoteExpired =>
      _quote?.expiresAt != null && !_now.isBefore(_quote!.expiresAt!);

  Duration? get _remaining {
    final expires = _quote?.expiresAt ?? widget.scanSession.expiresAt;
    if (expires == null) return null;
    final value = expires.difference(_now);
    return value.isNegative ? Duration.zero : value;
  }

  int? _grossValue() => JovxCurrency.parseInput(_amountController.text);

  void _onAmountChanged() {
    if (_receipt != null) return;
    if (_quote != null) {
      setState(() {
        _quote = null;
        _error = null;
        _forceRescan = false;
        _idempotencyKey = widget.repository.newIdempotencyKey();
      });
    }
  }

  Future<void> _requestQuote() async {
    FocusScope.of(context).unfocus();
    if (_quoting || _confirming || _receipt != null) return;
    if (!_formKey.currentState!.validate()) return;
    if (_scanExpired) {
      setState(() => _error = partnerErrorText(
            JovxApiException('JOVX_SCAN_SESSION_EXPIRED'),
          ));
      return;
    }

    final gross = _grossValue()!;
    setState(() {
      _quoting = true;
      _error = null;
      _forceRescan = false;
      _quote = null;
    });

    try {
      final quote = await widget.repository.quote(
        scanSessionId: widget.scanSession.scanSessionId,
        grossSyp: gross,
      );
      if (!mounted) return;
      setState(() {
        _quote = quote;
        _idempotencyKey = widget.repository.newIdempotencyKey();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = partnerErrorText(error);
        _forceRescan = partnerErrorRequiresRescan(error);
      });
    } finally {
      if (mounted) setState(() => _quoting = false);
    }
  }

  Future<void> _confirm() async {
    if (_confirming || _quoting || _receipt != null) return;
    final quote = _quote;
    if (quote == null) {
      setState(() => _error = 'احسب الخصم أولًا ثم أكّد العملية.');
      return;
    }
    if (_scanExpired || _quoteExpired) {
      setState(() => _error = partnerErrorText(
            JovxApiException('JOVX_SCAN_SESSION_EXPIRED'),
          ));
      return;
    }

    final gross = _grossValue();
    if (gross == null || gross != quote.grossSyp) {
      setState(() {
        _quote = null;
        _error = 'المبلغ تغيّر. احسب الخصم من جديد قبل التأكيد.';
      });
      return;
    }

    setState(() {
      _confirming = true;
      _error = null;
      _forceRescan = false;
    });

    try {
      // Keep the exact same key during retries. The backend ties it to this
      // scan session and returns the original transaction instead of duplicating it.
      final receipt = await widget.repository.confirm(
        scanSessionId: widget.scanSession.scanSessionId,
        grossSyp: gross,
        idempotencyKey: _idempotencyKey,
      );
      if (!mounted) return;
      setState(() => _receipt = receipt);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (error is JovxApiException &&
            {'NETWORK_TIMEOUT', 'NETWORK_ERROR'}.contains(error.code)) {
          _error =
              'لم يصلنا تأكيد نهائي من السيرفر. اضغط تأكيد العملية مرة أخرى؛ سيُستخدم نفس رقم العملية لمنع تسجيلها مرتين.';
        } else {
          _error = partnerErrorText(error);
        }
        _forceRescan = partnerErrorRequiresRescan(error);
      });
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  void _finish(PartnerTransactionExit exit) {
    Navigator.of(context).pop(exit);
  }

  @override
  Widget build(BuildContext context) {
    final receipt = _receipt;
    return PopScope(
      canPop: !_confirming,
      child: Scaffold(
        appBar: AppBar(
          title: Text(receipt == null ? 'تأكيد عملية الخصم' : 'تمت العملية'),
        ),
        body: SafeArea(
          child: receipt == null ? _buildTransaction(context) : _buildSuccess(context, receipt),
        ),
      ),
    );
  }

  Widget _buildTransaction(BuildContext context) {
    final member = widget.scanSession.member;
    final quote = _quote;
    final remaining = _remaining;
    final expired = _scanExpired || _quoteExpired;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        const PartnerScreenIntro(
          eyebrow: '٢ من ٣ • قيمة الشراء',
          title: 'احسب الخصم قبل التأكيد',
          subtitle: 'تأكد من العضو، أدخل قيمة الفاتورة، ثم دع السيرفر يحسب الخصم والصافي.',
          icon: Icons.calculate_rounded,
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'عضوية موثقة',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(
                  member.fullName.isEmpty ? 'عضو JOVX' : member.fullName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text('رقم العضوية: ${member.memberNumber}'),
                if (member.planCode.isNotEmpty) Text('الخطة: ${member.planCode}'),
                if (member.membershipExpiresAt != null)
                  Text('تنتهي العضوية: ${_date(member.membershipExpiresAt!)}'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      expired ? Icons.timer_off_outlined : Icons.timer_outlined,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        expired
                            ? 'انتهت صلاحية جلسة المسح. أعد مسح العضو.'
                            : remaining == null
                                ? 'جلسة المسح فعالة.'
                                : 'صلاحية المسح المتبقية: ${_duration(remaining)}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(JovxSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PartnerSectionTitle(
                  title: 'قيمة الفاتورة',
                  subtitle: 'المبلغ قبل تطبيق خصم JOVX',
                ),
                const SizedBox(height: 12),
                Form(
                  key: _formKey,
                  child: TextFormField(
                    controller: _amountController,
                    enabled: !_confirming && !expired,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                    decoration: const InputDecoration(
                      labelText: 'المبلغ',
                      hintText: '2500',
                      helperText: 'بالليرة الجديدة: 2500 تعادل 250000 بالقيمة القديمة' ,
                      suffixText: 'SYP',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (value) {
                      final amount = _grossValue();
                      if (value == null || value.trim().isEmpty) return 'أدخل قيمة الفاتورة.';
                      if (amount == null || amount <= 0) return 'أدخل مبلغًا صحيحًا أكبر من صفر.';
                      return null;
                    },
                    onFieldSubmitted: (_) => _requestQuote(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: (_quoting || _confirming || expired) ? null : _requestQuote,
          icon: _quoting
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.calculate_outlined),
          label: Text(_quoting ? 'جاري الحساب...' : 'احسب الخصم'),
        ),
        if (quote != null) ...[
          const SizedBox(height: 16),
          _QuoteCard(quote: quote),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: (_confirming || expired) ? null : _confirm,
            icon: _confirming
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(_confirming ? 'جاري تسجيل العملية...' : 'تأكيد وتسجيل العملية'),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 14),
          _ErrorCard(
            message: _error!,
            actionLabel: _forceRescan || expired ? 'إعادة المسح' : null,
            onAction: _forceRescan || expired
                ? () => _finish(PartnerTransactionExit.rescan)
                : null,
          ),
        ],
        if (expired) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _finish(PartnerTransactionExit.rescan),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('إعادة مسح العضو'),
          ),
        ],
      ],
    );
  }

  Widget _buildSuccess(BuildContext context, PartnerTransactionReceipt receipt) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        PartnerScreenIntro(
          eyebrow: '٣ من ٣ • إيصال العملية',
          title: receipt.duplicate ? 'العملية مسجلة مسبقًا' : 'تمت العملية بنجاح',
          subtitle: receipt.duplicate
              ? 'لم ننشئ عملية ثانية؛ تم استرجاع نتيجة العملية الأصلية بأمان.'
              : 'تم تثبيت الخصم وتسجيل العملية. يمكنك الآن خدمة العضو التالي.',
          icon: receipt.duplicate ? Icons.verified_user_outlined : Icons.check_circle_rounded,
          trailing: const JovxStatusPill(label: 'مؤكدة', kind: JovxStatusKind.success),
        ),
        if (receipt.duplicate) ...[
          const SizedBox(height: 8),
          const Text(
            'لم يتم إنشاء عملية ثانية. تم استرجاع نتيجة العملية الأصلية.',
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _ReceiptRow(label: 'قيمة الفاتورة', value: formatSyp(receipt.grossSyp)),
                _ReceiptRow(label: 'خصم العضو', value: '- ${formatSyp(receipt.discountSyp)}'),
                _ReceiptRow(label: 'المبلغ بعد الخصم', value: formatSyp(receipt.netSyp), strong: true),
                _ReceiptRow(label: 'نسبة الخصم', value: formatDiscountBps(receipt.discountBps)),
                _ReceiptRow(label: 'النقاط المكتسبة', value: '${receipt.pointsEarned} نقطة'),
                const Divider(height: 28),
                _ReceiptRow(label: 'رقم العملية', value: receipt.transactionId),
                if (receipt.confirmedAt != null)
                  _ReceiptRow(label: 'الوقت', value: _dateTime(receipt.confirmedAt!)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => _finish(PartnerTransactionExit.rescan),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('مسح عضو آخر'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _finish(PartnerTransactionExit.completed),
          icon: const Icon(Icons.dashboard_outlined),
          label: const Text('العودة للوحة الشريك'),
        ),
      ],
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote});

  final PartnerQuote quote;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'عرض الخصم المحسوب من السيرفر',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                JovxStatusPill(
                  label: formatDiscountBps(quote.discountBps),
                  kind: JovxStatusKind.gold,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ReceiptRow(label: 'الفاتورة', value: formatSyp(quote.grossSyp)),
            _ReceiptRow(label: 'الخصم', value: '- ${formatSyp(quote.discountSyp)}'),
            _ReceiptRow(label: 'الصافي', value: formatSyp(quote.netSyp), strong: true),
            _ReceiptRow(label: 'النسبة', value: formatDiscountBps(quote.discountBps)),
            _ReceiptRow(label: 'النقاط', value: '${quote.pointsEarned} نقطة'),
            if (quote.offerName.isNotEmpty)
              _ReceiptRow(label: 'العرض', value: quote.offerName),
          ],
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = strong
        ? Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: JovxColors.evergreen,
            )
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline),
                const SizedBox(width: 10),
                Expanded(child: Text(message)),
              ],
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 10),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

String _date(DateTime value) {
  final local = value.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)}';
}

String _dateTime(DateTime value) {
  final local = value.toLocal();
  return '${_date(local)} ${_two(local.hour)}:${_two(local.minute)}';
}

String _two(int value) => value.toString().padLeft(2, '0');

String _duration(Duration value) {
  final seconds = value.inSeconds.clamp(0, 24 * 60 * 60);
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${rest.toString().padLeft(2, '0')}';
}
