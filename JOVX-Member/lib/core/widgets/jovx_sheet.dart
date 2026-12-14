import 'package:flutter/material.dart';

/// The one bottom sheet of the member app: a modal sheet with the theme's
/// rounded top and surface, a drag handle, full-height scroll control, the
/// bottom safe area and the keyboard inset already handled.
///
/// The content therefore must not add its own `SafeArea` or `viewInsets`
/// padding, and only needs its own horizontal/bottom padding. Returns what the
/// sheet pops with, or null when it is dismissed.
///
/// Sheets with another look (a cream surface with a bigger radius, a sheet
/// that sizes itself with `FractionallySizedBox`) can keep calling
/// `showModalBottomSheet` until the owner decides they follow this one.
Future<T?> showJovxSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  // Keeps a tall sheet off the status bar, the notch and the side cut-outs;
  // the frame below handles the bottom and the keyboard.
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: backgroundColor,
  builder: (sheetContext) => _JovxSheetFrame(builder: builder),
);

/// Lifts the content above the keyboard and keeps it off the system bar. The
/// keyboard inset is removed from the media query below it so a child that
/// also reads it does not lift twice.
class _JovxSheetFrame extends StatelessWidget {
  const _JovxSheetFrame({required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(
      bottom: MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: SafeArea(top: false, child: Builder(builder: builder)),
    ),
  );
}
