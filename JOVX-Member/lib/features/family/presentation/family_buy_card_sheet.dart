import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';

import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/widgets/holder_only_sheet.dart';
import '../../../core/widgets/jovx_gate_sheet.dart';
import '../../../core/app/jovx_controller.dart';
import '../../auth/presentation/guest_gate.dart';

/// «امسح واربح» and the bar's «شاهد واربح» are locked for a family member: the
/// holder-only sheet with one button that opens the card activation screen on
/// top of the page, so he can buy a card of his own. Backing out of the
/// activation returns to the page he was on; a finished activation opens the
/// sign-in screen on top of it (owner decision 2026-12-17, as for a visitor).
Future<void> showFamilyBuyCardSheet(
  BuildContext context, {
  required JovxController controller,
  @visibleForTesting WidgetBuilder? activationBuilder,
}) => showHolderOnlySheet(
  context,
  body: JovxFamilyStrings.holderOnlyBuyBody,
  actions: [
    JovxGateAction(
      key: const Key('family-buy-card'),
      label: JovxFamilyStrings.buyOwnCard,
      filled: true,
      onPressed: (sheetContext) {
        final navigator = Navigator.of(sheetContext, rootNavigator: true);
        navigator.pop();
        openGuestCardActivation(
          navigator,
          controller,
          activationBuilder: activationBuilder,
        );
      },
    ),
  ],
);
