import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_wallets.dart';
import 'partner_wallet_strings.dart';
import 'wallet_decision_controller.dart';
import 'wallet_method_chips.dart';

/// Asks for what a decision needs (a confirmation, the payout of a refund or
/// the reason of a refusal), sends it and tells the result. True when the
/// server decided the request.
Future<bool> reviewWalletRequest(
  BuildContext context,
  WalletDecisionController controller,
  WalletRequest request, {
  required bool approve,
}) async {
  if (controller.busy) return false;
  final partner = request.partnerName.isEmpty
      ? PartnerWalletStrings.unnamedPartner
      : request.partnerName;
  final bool done;
  if (!approve) {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectDialog(request: request),
    );
    if (reason == null) return false;
    done = await controller.reject(request, reason);
  } else if (request.kind == WalletRequestKind.refund) {
    final payout = await showDialog<_Payout>(
      context: context,
      builder: (_) => _ApproveRefundDialog(request: request, partner: partner),
    );
    if (payout == null) return false;
    done = await controller.approve(
      request,
      payoutMethod: payout.method,
      payoutReference: payout.reference,
    );
  } else {
    final accepted = await confirmAdmin(
      context,
      title: PartnerWalletStrings.approveTitle(request.kind),
      body: PartnerWalletStrings.approveBody(request, partner),
      confirm: PartnerWalletStrings.approve(request.kind),
    );
    if (!accepted) return false;
    done = await controller.approve(request);
  }
  if (!context.mounted) return done;
  final refused = controller.decisionFailure;
  if (done) {
    showAdminSnack(
      context,
      approve
          ? PartnerWalletStrings.approved(request.kind)
          : PartnerWalletStrings.rejected,
    );
  } else if (refused != null) {
    showAdminSnack(
      context,
      PartnerWalletStrings.decisionFailure(refused),
      error: true,
    );
  }
  return done;
}

typedef _Payout = ({WalletPaymentMethod method, String reference});

/// The refusal of a request: the server requires the reason.
class _RejectDialog extends StatefulWidget {
  const _RejectDialog({required this.request});

  final WalletRequest request;

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final reason = TextEditingController();

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typed = reason.text.trim();
    return AlertDialog(
      title: Text(PartnerWalletStrings.rejectTitle(widget.request.kind)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(PartnerWalletStrings.rejectBody(widget.request)),
            const SizedBox(height: AdminSpace.sm),
            TextField(
              key: const Key('wallet-reject-reason'),
              controller: reason,
              autofocus: true,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: PartnerWalletStrings.rejectReason,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(PartnerWalletStrings.back),
        ),
        FilledButton(
          key: const Key('wallet-reject-confirm'),
          style: adminDangerButton,
          onPressed: typed.isEmpty
              ? null
              : () => Navigator.pop(context, typed),
          child: const Text(PartnerWalletStrings.rejectConfirm),
        ),
      ],
    );
  }
}

/// The approval of a refund: the server requires how the money was paid out.
class _ApproveRefundDialog extends StatefulWidget {
  const _ApproveRefundDialog({required this.request, required this.partner});

  final WalletRequest request;
  final String partner;

  @override
  State<_ApproveRefundDialog> createState() => _ApproveRefundDialogState();
}

class _ApproveRefundDialogState extends State<_ApproveRefundDialog> {
  final reference = TextEditingController();
  WalletPaymentMethod? method;

  @override
  void dispose() {
    reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chosen = method;
    return AlertDialog(
      title: Text(PartnerWalletStrings.approveTitle(widget.request.kind)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              PartnerWalletStrings.approveBody(widget.request, widget.partner),
            ),
            const SizedBox(height: AdminSpace.sm),
            WalletMethodChips(
              label: PartnerWalletStrings.payoutMethod,
              selected: chosen,
              onSelected: (next) => setState(() => method = next),
            ),
            const SizedBox(height: AdminSpace.sm),
            TextField(
              key: const Key('wallet-payout-reference'),
              controller: reference,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: PartnerWalletStrings.payoutReferenceField,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(PartnerWalletStrings.back),
        ),
        FilledButton(
          key: const Key('wallet-approve-confirm'),
          onPressed: chosen == null
              ? null
              : () => Navigator.pop<_Payout>(context, (
                  method: chosen,
                  reference: reference.text.trim(),
                )),
          child: Text(PartnerWalletStrings.approve(widget.request.kind)),
        ),
      ],
    );
  }
}
