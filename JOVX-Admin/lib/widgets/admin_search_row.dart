import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';

/// The search box with its square filter button beside it, the same look as
/// the products search of the member app (`JovxSearchRow`).
class AdminSearchRow extends StatelessWidget {
  const AdminSearchRow({
    super.key,
    required this.controller,
    required this.hintText,
    required this.clearTooltip,
    required this.filterTooltip,
    required this.onChanged,
    required this.onClear,
    required this.onFilter,
    this.onSubmitted,
    this.filterCount = 0,
    this.onTools,
    this.toolsTooltip,
    this.toolsIcon = Icons.widgets_outlined,
    this.toolsKey = const Key('search-tools'),
  });

  final TextEditingController controller;
  final String hintText;
  final String clearTooltip;
  final String filterTooltip;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilter;
  final VoidCallback? onSubmitted;

  /// A second square button for the other doors of the page; none when null.
  final VoidCallback? onTools;
  final String? toolsTooltip;
  final IconData toolsIcon;
  final Key toolsKey;

  /// How many filters are on; the button is filled green while any is.
  final int filterCount;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AdminRadius.medium);
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: const BorderSide(color: AdminPalette.line),
    );
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted?.call(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: hintText,
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: clearTooltip,
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: AdminPalette.surface,
              border: border,
              enabledBorder: border,
            ),
          ),
        ),
        const SizedBox(width: AdminSpace.xs),
        AdminFilterButton(
          tooltip: filterTooltip,
          onTap: onFilter,
          count: filterCount,
        ),
        if (onTools != null) ...[
          const SizedBox(width: AdminSpace.xs),
          _SquareButton(
            buttonKey: toolsKey,
            tooltip: toolsTooltip ?? '',
            onTap: onTools!,
            child: Icon(toolsIcon, color: AdminPalette.forest),
          ),
        ],
      ],
    );
  }
}

/// The sliders button of a list: white, and filled green while a filter is on.
class AdminFilterButton extends StatelessWidget {
  const AdminFilterButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.count,
  });

  final String tooltip;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    final on = count > 0;
    return _SquareButton(
      buttonKey: const Key('search-filter'),
      tooltip: tooltip,
      onTap: onTap,
      filled: on,
      child: Badge(
        isLabelVisible: on,
        backgroundColor: AdminPalette.gold,
        textColor: AdminPalette.forest,
        label: Text('$count'),
        child: Icon(
          Icons.tune_rounded,
          color: on ? AdminPalette.surface : AdminPalette.forest,
        ),
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.buttonKey,
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.filled = false,
  });

  static const _size = 48.0;

  final Key buttonKey;
  final String tooltip;
  final VoidCallback onTap;
  final Widget child;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AdminRadius.medium);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? AdminPalette.forest : AdminPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: filled ? AdminPalette.forest : AdminPalette.line,
          ),
        ),
        child: InkWell(
          key: buttonKey,
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox.square(
            dimension: _size,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
