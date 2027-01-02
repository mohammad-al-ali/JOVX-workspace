import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_wallet_strings.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_whatsapp_button.dart';
import '../domain/partner_wallet_repository.dart';
import 'partner_sell_controller.dart' show newSaleRequestId;
import 'partner_wallet_controller.dart';

String methodLabel(PartnerPaymentMethod m) => JovxPartnerWalletStrings.methods[m.name]!;

/// Opens the request form. Completes with the amount once the server accepted the request.
Future<int?> showPartnerWalletRequestSheet(
  BuildContext context, {
  required PartnerWalletController controller,
  required PartnerWallet wallet,
  required PartnerWalletRequestKind kind,
}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  isDismissible: false,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => Directionality(
    textDirection: jovxTextDirection,
    child: PartnerWalletRequestSheet(controller: controller, wallet: wallet, kind: kind),
  ),
);

/// One request form. The request id is made once when the form opens, so sending again
/// after a lost answer returns the first request instead of making a second.
class PartnerWalletRequestSheet extends StatefulWidget {
  const PartnerWalletRequestSheet({super.key, required this.controller, required this.wallet, required this.kind});

  final PartnerWalletController controller;
  final PartnerWallet wallet;
  final PartnerWalletRequestKind kind;

  @override
  State<PartnerWalletRequestSheet> createState() => _PartnerWalletRequestSheetState();
}

class _PartnerWalletRequestSheetState extends State<PartnerWalletRequestSheet> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _note = TextEditingController();
  final _requestId = newSaleRequestId();
  PartnerPaymentMethod _method = PartnerPaymentMethod.cash;
  bool _busy = false;
  String? _fieldError;
  String? _error;

  bool get _topup => widget.kind == PartnerWalletRequestKind.topup;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Only what the phone can know from the server's own numbers; the server decides.
  String? _check(int? n) {
    final w = widget.wallet;
    if (n == null || n <= 0) return JovxPartnerWalletStrings.amountInvalid;
    if (_topup && (n < w.minTopup || n > w.maxTopup)) {
      return JovxPartnerWalletStrings.range(JovxCurrency.format(w.minTopup), JovxCurrency.format(w.maxTopup));
    }
    if (!_topup && n > w.balance) return JovxPartnerWalletStrings.moreThanBalance(JovxCurrency.format(w.balance));
    return null;
  }

  Future<void> _submit() async {
    final n = int.tryParse(_amount.text.trim());
    final problem = _check(n);
    if (problem != null) {
      setState(() => _fieldError = problem);
      return;
    }
    setState(() {
      _busy = true;
      _fieldError = null;
      _error = null;
    });
    try {
      await widget.controller.submit(
        widget.kind,
        PartnerWalletDraft(
          requestId: _requestId,
          amount: n!,
          method: _topup ? PartnerPaymentMethod.other : _method,
          reference: _topup ? '' : _reference.text,
          note: _topup ? JovxPartnerWalletStrings.topupNote : _note.text,
        ),
      );
      if (mounted) Navigator.pop(context, n);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = partnerWalletErrorText(e);
        });
      }
    }
  }

  InputDecoration _deco(String label, {String? error}) => InputDecoration(
    labelText: label,
    errorText: error,
    filled: true,
    fillColor: JovxColors.softWhite,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _topup ? JovxPartnerWalletStrings.topupTitle : JovxPartnerWalletStrings.refundTitle,
              style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 20),
            ),
            const SizedBox(height: 6),
            Text(
              _topup ? JovxPartnerWalletStrings.topupHelp : JovxPartnerWalletStrings.refundHelp,
              style: JovxTypography.body.copyWith(color: JovxColors.gray),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('wallet-amount'),
              controller: _amount,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              inputFormatters: [const JovxDigitsInputFormatter(maxDigits: 13)],
              textDirection: TextDirection.ltr,
              decoration: _deco(JovxPartnerWalletStrings.amountLabel, error: _fieldError),
              onChanged: (_) {
                if (_fieldError != null) setState(() => _fieldError = null);
              },
            ),
            if (!_topup) ...[
            const SizedBox(height: 14),
            Text(
              _topup ? JovxPartnerWalletStrings.methodLabel : JovxPartnerWalletStrings.refundMethodLabel,
              style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final m in PartnerPaymentMethod.values)
                  ChoiceChip(
                    key: ValueKey('wallet-method-${m.name}'),
                    label: Text(methodLabel(m)),
                    selected: _method == m,
                    onSelected: _busy ? null : (_) => setState(() => _method = m),
                    selectedColor: JovxColors.mintSoft,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('wallet-reference'),
              controller: _reference,
              enabled: !_busy,
              textDirection: TextDirection.ltr,
              maxLength: 200,
              decoration: _deco(JovxPartnerWalletStrings.referenceLabel).copyWith(counterText: ''),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('wallet-note'),
              controller: _note,
              enabled: !_busy,
              maxLength: 500,
              decoration: _deco(JovxPartnerWalletStrings.noteLabel).copyWith(counterText: ''),
            ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, key: const Key('wallet-error'), style: const TextStyle(color: JovxColors.error)),
              ),
            const SizedBox(height: 16),
            if (_topup)
              JovxWhatsappButton(
                key: const Key('wallet-send'),
                onPressed: _busy ? null : _submit,
                label: _busy ? JovxPartnerWalletStrings.sending : JovxPartnerWalletStrings.topupSendWhatsapp,
              )
            else
              FilledButton(
                key: const Key('wallet-send'),
                onPressed: _busy ? null : _submit,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: JovxColors.evergreen),
                child: Text(_busy ? JovxPartnerWalletStrings.sending : JovxPartnerWalletStrings.send),
              ),
            TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: Text(JovxPartnerWalletStrings.cancel),
            ),
          ],
        ),
      ),
    ),
  );
}
