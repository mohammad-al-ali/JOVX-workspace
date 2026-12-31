import 'package:flutter/material.dart';
import 'package:jovx_scanner/jovx_scanner.dart';

import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_card_claim_strings.dart';
import 'card_claim_controller.dart';

/// The camera step. A code that reads well is asked about at once.
class CardClaimScanView extends StatelessWidget {
  const CardClaimScanView({super.key, required this.controller});

  final CardClaimController controller;

  @override
  Widget build(BuildContext context) {
    final problem = controller.problem;
    return JovxScannerView(
      onCode: controller.onScanned,
      hint: JovxCardClaimStrings.scanHint,
      unavailableHint: JovxCardClaimStrings.cameraPermissionHint,
      notice: problem == null ? null : JovxCardClaimStrings.problem(problem),
      footer: FilledButton.tonal(
        onPressed: controller.enterCodeManually,
        child: Text(JovxCardClaimStrings.typeCode),
      ),
    );
  }
}

/// The code as printed on the card, for a camera that cannot read it.
class CardCodeView extends StatefulWidget {
  const CardCodeView({super.key, required this.controller});

  final CardClaimController controller;

  @override
  State<CardCodeView> createState() => _CardCodeViewState();
}

class _CardCodeViewState extends State<CardCodeView> {
  late final _code = TextEditingController(text: widget.controller.cardCode);

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() => widget.controller.submitCode(_code.text);

  @override
  Widget build(BuildContext context) {
    final problem = widget.controller.problem;
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        TextField(
          controller: _code,
          autofocus: true,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enableSuggestions: false,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: JovxCardClaimStrings.cardCodeLabel,
            errorText: problem == null ? null : JovxCardClaimStrings.problem(problem),
            errorMaxLines: 3,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _submit, child: Text(JovxCardClaimStrings.continueLabel)),
      ],
    );
  }
}
