import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_spacing.dart';
import '../design/jovx_typography.dart';
import 'jovx_search_row.dart';
import 'jovx_sheet.dart';

/// The filter button of every list: white, and filled green with a count while
/// something is chosen. The same button that sits beside a search box.
class JovxFilterButton extends StatelessWidget {
  const JovxFilterButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.count,
  });

  final String tooltip;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) => JovxSquareButton(
    JovxSearchAction(
      icon: Icons.tune_rounded,
      tooltip: tooltip,
      onTap: onTap,
      selected: count > 0,
      count: count,
    ),
  );
}

/// The choices behind a filter button. Null when dismissed; the record carries
/// the chosen value, which may itself be null («الكل»).
Future<({T value})?> showJovxFilterSheet<T>(
  BuildContext context, {
  required String title,
  required T current,
  required List<({T value, String label, Key key})> options,
}) => showJovxSheet<({T value})>(
  context: context,
  builder: (sheet) => SingleChildScrollView(
    padding: const EdgeInsets.only(bottom: JovxSpacing.sm),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: JovxSpacing.md,
            vertical: JovxSpacing.xs,
          ),
          child: Text(title, style: JovxTypography.sectionTitle),
        ),
        for (final option in options)
          ListTile(
            key: option.key,
            selected: option.value == current,
            selectedColor: JovxColors.evergreen,
            selectedTileColor: JovxColors.mintSoft,
            title: Text(option.label),
            trailing: option.value == current
                ? const Icon(Icons.check_rounded)
                : null,
            onTap: () => Navigator.pop(sheet, (value: option.value)),
          ),
      ],
    ),
  ),
);

/// Beside a filter button: what is chosen, removable in one tap, or nothing.
class JovxFilterLine extends StatelessWidget {
  const JovxFilterLine({
    super.key,
    required this.button,
    this.leading,
    this.chosen,
    this.onClear,
  });

  final Widget button;

  /// The section title, when the button belongs to one.
  final Widget? leading;
  final String? chosen;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (leading != null) ...[leading!, const SizedBox(width: JovxSpacing.xs)],
      Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: chosen == null
              ? const SizedBox.shrink()
              : InputChip(label: Text(chosen!), onDeleted: onClear),
        ),
      ),
      const SizedBox(width: JovxSpacing.xs),
      button,
    ],
  );
}
