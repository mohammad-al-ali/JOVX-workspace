import 'package:flutter/material.dart';
import 'package:jovx_scanner/jovx_scanner.dart';

import '../../../core/localization/jovx_card_claim_strings.dart';
import 'card_claim_controller.dart';

/// The camera step. A scan only reads the code off the card; nothing is sent
/// until the member submits the form.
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
        child: const Text(JovxCardClaimStrings.typeCode),
      ),
    );
  }
}
