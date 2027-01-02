import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// The first press on any field below selects all it holds, so typing replaces it; the
/// next press places the cursor as usual. One place for every field of the app.
///
/// A text of several lines keeps its cursor: one press and a letter would erase it all.
class JovxSelectAllOnFocus extends StatefulWidget {
  const JovxSelectAllOnFocus({super.key, required this.child});
  final Widget child;

  @override
  State<JovxSelectAllOnFocus> createState() => _JovxSelectAllOnFocusState();
}

class _JovxSelectAllOnFocusState extends State<JovxSelectAllOnFocus> {
  /// A field's press area reaches past its text by about this much.
  static const _fieldPadding = 30.0;

  FocusNode? _lastField;
  Offset? _press;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusChanged);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    FocusManager.instance.removeListener(_focusChanged);
    super.dispose();
  }

  void _pointer(PointerEvent event) {
    if (event is PointerDownEvent) _press = event.position;
  }

  void _focusChanged() {
    final node = FocusManager.instance.primaryFocus;
    final field = node?.context?.findAncestorStateOfType<EditableTextState>();
    if (node == null || field == null) return;
    // Back from a dialog or another app, the field keeps its cursor where the person left it.
    final back = identical(node, _lastField);
    _lastField = node;
    if (back && !_pressed(field)) return;
    if (field.widget.maxLines != 1 || field.widget.readOnly) return;
    // After this frame the press has placed its cursor.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || !field.mounted || !node.hasPrimaryFocus) return;
        final text = field.widget.controller;
        text.selection = TextSelection(baseOffset: 0, extentOffset: text.text.length);
      })
      ..ensureVisualUpdate();
  }

  bool _pressed(EditableTextState field) {
    final press = _press;
    final box = field.context.findRenderObject();
    if (press == null || box is! RenderBox || !box.hasSize) return false;
    return (Offset.zero & box.size).inflate(_fieldPadding).contains(box.globalToLocal(press));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
