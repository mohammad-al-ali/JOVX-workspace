import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/utils/jovx_digits_input.dart';

/// What a field takes.
enum PartnerFieldKind { text, whole, decimal }

/// A field of the sale's dialogs. Its name stands above it in dark text, always readable,
/// not small and gray inside the border.
class PartnerDialogField extends StatelessWidget {
  const PartnerDialogField({
    super.key,
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.kind = PartnerFieldKind.whole,
    this.hint,
    this.error,
    this.autofocus = false,
    this.maxLength,
    this.maxDigits,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final PartnerFieldKind kind;
  final String? hint;
  final String? error;
  final bool autofocus;
  final int? maxLength;

  /// The longest number taken.
  final int? maxDigits;

  OutlineInputBorder _border(Color color, [double width = 1.2]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(JovxRadii.md),
    borderSide: BorderSide(color: color, width: width),
  );

  @override
  Widget build(BuildContext context) {
    final number = kind != PartnerFieldKind.text;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(
              label,
              style: JovxTypography.label.copyWith(color: JovxColors.ink, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            label: label,
            child: TextField(
              key: fieldKey,
              controller: controller,
              autofocus: autofocus,
              maxLength: maxLength,
              textInputAction: TextInputAction.next,
              keyboardType: number
                  ? TextInputType.numberWithOptions(decimal: kind == PartnerFieldKind.decimal)
                  : TextInputType.text,
              inputFormatters: [
                if (kind == PartnerFieldKind.whole) JovxDigitsInputFormatter(maxDigits: maxDigits),
                // 100.00 is the longest percent.
                if (kind == PartnerFieldKind.decimal) const JovxDigitsInputFormatter.decimal(maxDigits: 6),
              ],
              textDirection: number ? TextDirection.ltr : null,
              textAlign: number ? TextAlign.right : TextAlign.start,
              style: JovxTypography.bodyStrong.copyWith(color: JovxColors.ink, fontSize: 17),
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                errorText: error,
                errorMaxLines: 2,
                counterText: '',
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                enabledBorder: _border(JovxColors.gray),
                focusedBorder: _border(JovxColors.success, 2),
                errorBorder: _border(JovxColors.error),
                focusedErrorBorder: _border(JovxColors.error, 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
