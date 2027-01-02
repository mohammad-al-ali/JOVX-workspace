import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_l10n.dart';
import '../../../core/localization/jovx_partner_sales_strings.dart';

/// Asks for a member's code by hand, for a card the camera cannot read. Null when closed
/// without one. [code] keeps what was typed, so a refused code can be corrected.
Future<String?> showPartnerCodeSheet(BuildContext context, TextEditingController code) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: Colors.white,
  builder: (_) => Directionality(
    textDirection: jovxTextDirection,
    child: _PartnerCodeSheet(code: code),
  ),
);

class _PartnerCodeSheet extends StatelessWidget {
  const _PartnerCodeSheet({required this.code});
  final TextEditingController code;

  @override
  Widget build(BuildContext context) {
    void submit() {
      final text = code.text.trim();
      if (text.isNotEmpty) Navigator.of(context).pop(text);
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(JovxPartnerSalesStrings.typeCode, style: JovxTypography.sectionTitle),
            const SizedBox(height: 14),
            TextField(
              key: const Key('sell-code'),
              controller: code,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.done,
              maxLength: 200,
              onSubmitted: (_) => submit(),
              decoration: InputDecoration(
                hintText: JovxPartnerSalesStrings.codeHint,
                counterText: '',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
              ),
            ),
            const SizedBox(height: 14),
            ListenableBuilder(
              listenable: code,
              builder: (context, _) => FilledButton(
                key: const Key('sell-continue'),
                onPressed: code.text.trim().isEmpty ? null : submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: JovxColors.evergreen,
                ),
                child: Text(JovxPartnerSalesStrings.continueButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
