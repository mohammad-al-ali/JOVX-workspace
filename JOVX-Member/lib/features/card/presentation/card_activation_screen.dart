import 'package:flutter/material.dart';

import '../../../core/localization/jovx_card_claim_strings.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/api_card_claim_repository.dart';
import 'card_claim_controller.dart';
import 'card_claim_form_view.dart';
import 'card_claim_result_views.dart';
import 'card_claim_scan_view.dart';

/// First PIN with the physical card: scan (or type) the code, phone, PIN twice.
/// The Spring claim does not sign the member in, so a success goes back to the
/// sign-in screen that opened this one. The done button pops with `true`, so a
/// caller that is not the sign-in screen (the visitor's gate) can open it.
class CardActivationScreen extends StatefulWidget {
  const CardActivationScreen({super.key, this.controller});

  /// Tests pass their own; the app uses the Spring claim.
  final CardClaimController? controller;

  @override
  State<CardActivationScreen> createState() => _CardActivationScreenState();
}

class _CardActivationScreenState extends State<CardActivationScreen> {
  late final CardClaimController _controller =
      widget.controller ??
      CardClaimController(repository: ApiCardClaimRepository());

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final step = _controller.step;
      return PopScope(
        canPop: step != CardClaimStep.recovery,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop)
            showJovxSnack(context, JovxCardClaimStrings.recoveryLeaveBlocked);
        },
        child: Scaffold(
          appBar: AppBar(
            title: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(JovxCardClaimStrings.title),
            ),
            actions: [
              if (step == CardClaimStep.form)
                IconButton(
                  tooltip: JovxCardClaimStrings.rescan,
                  onPressed: _controller.busy ? null : _controller.rescan,
                  icon: const Icon(Icons.qr_code_scanner),
                ),
            ],
          ),
          body: switch (step) {
            CardClaimStep.scan => CardClaimScanView(controller: _controller),
            CardClaimStep.form => CardClaimFormView(controller: _controller),
            CardClaimStep.recovery => CardClaimRecoveryView(
              controller: _controller,
            ),
            CardClaimStep.done => CardClaimDoneView(
              onBackToSignIn: () => Navigator.of(context).maybePop(true),
            ),
          },
        ),
      );
    },
  );
}
