import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_numbers.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_wallets.dart';
import 'partner_wallet_controller.dart';
import 'partner_wallet_strings.dart';
import 'wallet_method_chips.dart';

/// The administration's own top-up of one wallet, on
/// `POST /admin/wallets/{partnerId}/topups`. Pops with the stored request.
///
/// The form makes its request id once, so sending it again after an answer
/// that never arrived cannot add the points twice. The server decides the
/// limits and whether the partner can be topped up.
class WalletTopupScreen extends StatefulWidget {
  const WalletTopupScreen({
    super.key,
    required this.controller,
    required this.partnerName,
  });

  final PartnerWalletController controller;
  final String partnerName;

  @override
  State<WalletTopupScreen> createState() => _WalletTopupScreenState();
}

class _WalletTopupScreenState extends State<WalletTopupScreen> {
  late final String requestId = widget.controller.newRequestId();
  final amount = TextEditingController();
  final reference = TextEditingController();
  final note = TextEditingController();
  WalletPaymentMethod? method;
  String? amountError, methodError;
  PartnerWalletFailure? failure;

  /// What was sent when the answer never arrived; the retry sends it again
  /// unchanged, so the fields are locked while it is set.
  DirectTopup? unconfirmed;

  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    note.dispose();
    super.dispose();
  }

  /// The typed top-up, or null (with the field messages set) while incomplete.
  DirectTopup? _draft() {
    final points = parseAdminWholeNumber(amount.text);
    final chosen = method;
    setState(() {
      amountError = points == null || points < 1
          ? PartnerWalletStrings.amountInvalid
          : null;
      methodError = chosen == null ? PartnerWalletStrings.methodRequired : null;
    });
    if (points == null || points < 1 || chosen == null) return null;
    return DirectTopup(
      requestId: requestId,
      amount: points,
      method: chosen,
      reference: reference.text.trim(),
      note: note.text.trim(),
    );
  }

  Future<void> _submit() async {
    final c = widget.controller;
    if (c.busy) return;
    final topup = unconfirmed ?? _draft();
    if (topup == null) return;
    final accepted = await confirmAdmin(
      context,
      title: PartnerWalletStrings.topUpConfirmTitle,
      body: PartnerWalletStrings.topUpConfirmBody(
        topup.amount,
        widget.partnerName,
      ),
      confirm: PartnerWalletStrings.topUpConfirm,
    );
    if (!accepted || !mounted) return;
    setState(() => failure = null);
    final stored = await c.topUp(topup);
    if (!mounted) return;
    if (stored != null) {
      Navigator.pop(context, stored);
      return;
    }
    final refused = c.topupFailure ?? PartnerWalletFailure.unknown;
    setState(() {
      failure = refused;
      unconfirmed =
          refused == PartnerWalletFailure.network ||
              refused == PartnerWalletFailure.unknown
          ? topup
          : null;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller;
      final wallet = c.wallet;
      final open = !c.busy && unconfirmed == null;
      final refused = failure;
      return Scaffold(
        appBar: AppBar(title: const Text(PartnerWalletStrings.topUpTitle)),
        body: ListView(
          padding: const EdgeInsets.all(AdminSpace.md),
          children: [
            if (c.busy) const LinearProgressIndicator(),
            Text(
              widget.partnerName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AdminSpace.xxs),
            Text(
              PartnerWalletStrings.topUpIntro,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AdminSpace.md),
            TextField(
              key: const Key('wallet-topup-amount'),
              controller: amount,
              enabled: open,
              keyboardType: TextInputType.number,
              inputFormatters: const [AdminDigitsInputFormatter()],
              textDirection: TextDirection.ltr,
              onChanged: (_) {
                if (amountError != null) setState(() => amountError = null);
              },
              decoration: InputDecoration(
                labelText: PartnerWalletStrings.amountField,
                helperText: wallet == null
                    ? null
                    : PartnerWalletStrings.limits(
                        wallet.minTopup,
                        wallet.maxTopup,
                      ),
                helperMaxLines: 2,
                errorText: amountError,
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: AdminSpace.md),
            WalletMethodChips(
              label: PartnerWalletStrings.paymentMethod,
              selected: method,
              enabled: open,
              error: methodError,
              onSelected: (next) => setState(() {
                method = next;
                methodError = null;
              }),
            ),
            const SizedBox(height: AdminSpace.md),
            TextField(
              key: const Key('wallet-topup-reference'),
              controller: reference,
              enabled: open,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: PartnerWalletStrings.referenceField,
                counterText: '',
              ),
            ),
            const SizedBox(height: AdminSpace.md),
            TextField(
              key: const Key('wallet-topup-note'),
              controller: note,
              enabled: open,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: PartnerWalletStrings.noteField,
                counterText: '',
              ),
            ),
            const SizedBox(height: AdminSpace.md),
            if (refused != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AdminSpace.sm),
                child: Text(
                  PartnerWalletStrings.topUpFailure(refused),
                  key: const Key('wallet-topup-failure'),
                  style: const TextStyle(color: AdminPalette.danger),
                ),
              ),
            FilledButton.icon(
              key: const Key('wallet-topup-submit'),
              onPressed: c.busy ? null : _submit,
              icon: c.busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_card_outlined),
              label: Text(
                c.busy
                    ? PartnerWalletStrings.topUpSending
                    : unconfirmed != null
                    ? PartnerWalletStrings.topUpRetry
                    : PartnerWalletStrings.topUpSubmit,
              ),
            ),
          ],
        ),
      );
    },
  );
}
