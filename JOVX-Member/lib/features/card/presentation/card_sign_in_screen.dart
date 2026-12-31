import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_card_claim_strings.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/api_card_claim_repository.dart';
import '../data/preferences_card_memory.dart';
import 'card_claim_controller.dart';
import 'card_claim_form_view.dart';
import 'card_claim_result_views.dart';
import 'card_claim_scan_view.dart';
import 'card_pin_view.dart';

/// Signing in with the printed card: scan it, the phone or the server says whether
/// it has a PIN, then either the PIN alone or, the first time, the phone and a new PIN.
/// A finished sign-in returns to the first route, the signed-in shell. The screen
/// pops with `true` when the member asks for the phone sign-in instead; the caller
/// opens it.
class CardSignInScreen extends StatefulWidget {
  const CardSignInScreen({super.key, required this.app, this.controller});

  final JovxController app;

  /// Tests pass their own; the app uses the Spring API.
  final CardClaimController? controller;

  @override
  State<CardSignInScreen> createState() => _CardSignInScreenState();
}

class _CardSignInScreenState extends State<CardSignInScreen> {
  late final CardClaimController _controller =
      widget.controller ??
      CardClaimController(repository: ApiCardClaimRepository(), memory: PreferencesCardMemory());

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  Future<bool> _signIn(String pin) async {
    final signedIn = await widget.app.cardLogin(_controller.cardCode, pin);
    await _controller.signInAnswered(signedIn: signedIn);
    if (signedIn && mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    return signedIn;
  }

  void _usePhone() => Navigator.of(context).pop(true);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final step = _controller.step;
      final onCard = step == CardClaimStep.pin || step == CardClaimStep.form || step == CardClaimStep.typeCode;
      return PopScope(
        canPop: step != CardClaimStep.recovery,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) showJovxSnack(context, JovxCardClaimStrings.recoveryLeaveBlocked);
        },
        child: Scaffold(
          appBar: AppBar(
            title: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(step == CardClaimStep.form ? JovxCardClaimStrings.title : JovxCardClaimStrings.signInTitle),
            ),
            actions: [
              if (onCard)
                IconButton(
                  tooltip: JovxCardClaimStrings.rescan,
                  onPressed: _controller.busy ? null : _controller.rescan,
                  icon: const Icon(Icons.qr_code_scanner),
                ),
            ],
          ),
          body: switch (step) {
            CardClaimStep.scan => CardClaimScanView(controller: _controller),
            CardClaimStep.typeCode => CardCodeView(controller: _controller),
            CardClaimStep.checking => const CardCheckingView(),
            CardClaimStep.pin => CardPinView(
              app: widget.app,
              justActivated: _controller.justActivated,
              onSubmit: _signIn,
            ),
            CardClaimStep.form => CardClaimFormView(controller: _controller),
            CardClaimStep.recovery => CardClaimRecoveryView(controller: _controller),
            CardClaimStep.stopped => CardStoppedView(controller: _controller, onUsePhone: _usePhone),
          },
        ),
      );
    },
  );
}
