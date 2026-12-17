import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';

import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/widgets/holder_only_sheet.dart';
import '../../../core/widgets/jovx_gate_sheet.dart';
import '../../card/presentation/card_activation_screen.dart';

/// «امسح واربح» and the bar's «شاهد واربح» are locked for a family member: the
/// holder-only sheet with one button that opens the card activation screen on
/// top of the page, so he can buy a card of his own. Backing out of the
/// activation returns to the page he was on.
Future<void> showFamilyBuyCardSheet(
  BuildContext context, {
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
        navigator.push<bool>(
          MaterialPageRoute(
            builder: (context) => Directionality(
              textDirection: TextDirection.rtl,
              child: activationBuilder?.call(context) ?? CardActivationScreen(),
            ),
          ),
        );
      },
    ),
  ],
);
