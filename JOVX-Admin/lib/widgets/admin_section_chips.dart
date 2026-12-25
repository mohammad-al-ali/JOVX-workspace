import 'package:flutter/material.dart';

import '../core/focus/admin_focus.dart';
import '../core/theme/admin_tokens.dart';

/// The row of chips that switches between the sections of a tab.
///
/// The chosen chip is always scrolled into view. [secondary] is the quieter
/// look for sections inside a section, so two rows never look alike.
class AdminSectionChips<T> extends StatefulWidget {
  const AdminSectionChips({
    super.key,
    required this.sections,
    required this.selected,
    required this.onSelected,
    this.highlighted,
    this.chipKey,
    this.secondary = false,
  });

  final Map<T, String> sections;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Whether the signed-in account works mainly on this section.
  final bool Function(T section)? highlighted;
  final Key Function(T section)? chipKey;
  final bool secondary;

  @override
  State<AdminSectionChips<T>> createState() => _AdminSectionChipsState<T>();
}

class _AdminSectionChipsState<T> extends State<AdminSectionChips<T>> {
  final _anchors = <T, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _reveal(Duration.zero);
  }

  @override
  void didUpdateWidget(AdminSectionChips<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) {
      _reveal(const Duration(milliseconds: 200));
    }
  }

  void _reveal(Duration duration) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final chip = _anchors[widget.selected]?.currentContext;
        if (!mounted || chip == null) return;
        final position = Scrollable.maybeOf(chip, axis: Axis.horizontal)?.position;
        final box = chip.findRenderObject();
        // Only this row moves: the page it sits in keeps its place.
        if (position == null || box == null) return;
        position.ensureVisible(box, alignment: .5, duration: duration);
      });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AdminSpace.md),
    child: Row(
      children: [
        for (final MapEntry(key: section, value: label)
            in widget.sections.entries)
          Padding(
            key: _anchors.putIfAbsent(section, GlobalKey.new),
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: AdminFocusGlow(
              enabled: widget.highlighted?.call(section) ?? false,
              child: _chip(section, label),
            ),
          ),
      ],
    ),
  );

  Widget _chip(T section, String label) {
    final chosen = widget.selected == section;
    return ChoiceChip(
      key: widget.chipKey?.call(section),
      label: Text(label),
      selected: chosen,
      showCheckmark: false,
      selectedColor: widget.secondary ? AdminPalette.mint : AdminPalette.forest,
      labelStyle: TextStyle(
        color: chosen && !widget.secondary
            ? AdminPalette.surface
            : AdminPalette.forest,
      ),
      onSelected: (_) => widget.onSelected(section),
    );
  }
}
