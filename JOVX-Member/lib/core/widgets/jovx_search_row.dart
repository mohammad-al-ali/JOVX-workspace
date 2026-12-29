import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_radius.dart';

/// One square button beside the search box, such as filters or favourites.
class JovxSearchAction {
  final Key? key;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  /// Filled green while on (a filter in use, favourites only).
  final bool selected;

  /// A count on the button; zero shows none.
  final int count;

  const JovxSearchAction({
    this.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.selected = false,
    this.count = 0,
  });
}

/// The search row at the top of the Partners page and the Store: the search
/// box with its square buttons beside it, the same look on both pages. Each
/// page keeps its own hint, search behaviour and buttons.
class JovxSearchRow extends StatelessWidget {
  static const buttonSize = 48.0;

  final TextEditingController controller;
  final String hintText;
  final String clearTooltip;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;

  /// Clears the box; when null the box is emptied and [onChanged] told.
  final VoidCallback? onClear;
  final int? maxLength;
  final Key? fieldKey;
  final List<JovxSearchAction> actions;

  const JovxSearchRow({
    super.key,
    required this.controller,
    required this.hintText,
    required this.clearTooltip,
    required this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.maxLength,
    this.fieldKey,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(JovxRadii.md),
      borderSide: const BorderSide(color: JovxColors.lightGray),
    );
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: fieldKey,
            controller: controller,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted?.call(),
            textInputAction: TextInputAction.search,
            maxLength: maxLength,
            decoration: InputDecoration(
              hintText: hintText,
              counterText: '',
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: clearTooltip,
                      onPressed: onClear ?? _clear,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: JovxColors.white,
              border: border,
              enabledBorder: border,
            ),
          ),
        ),
        for (final action in actions) ...[
          const SizedBox(width: 8),
          JovxSquareButton(action),
        ],
      ],
    );
  }

  void _clear() {
    controller.clear();
    onChanged('');
  }
}

class JovxSquareButton extends StatelessWidget {
  final JovxSearchAction action;
  const JovxSquareButton(this.action, {super.key});

  @override
  Widget build(BuildContext context) {
    final on = action.selected;
    final radius = BorderRadius.circular(JovxRadii.md);
    return SizedBox.square(
      dimension: JovxSearchRow.buttonSize,
      child: Material(
        color: on ? JovxColors.evergreen : JovxColors.white,
        borderRadius: radius,
        child: InkWell(
          key: action.key,
          onTap: action.onTap,
          borderRadius: radius,
          child: Tooltip(
            message: action.tooltip,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: on ? JovxColors.evergreen : JovxColors.lightGray,
                ),
              ),
              child: Center(
                child: Badge(
                  isLabelVisible: action.count > 0,
                  backgroundColor: JovxColors.warmAccent,
                  textColor: JovxColors.evergreen,
                  label: Text('${action.count}'),
                  child: Icon(
                    action.icon,
                    color: on ? JovxColors.white : JovxColors.evergreen,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
