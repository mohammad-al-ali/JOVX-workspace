import 'package:flutter/widgets.dart';

import 'jovx_locale.dart';

/// Rebuilds everything below when the language changes.
///
/// Texts are read through `jovxL10n`, which no widget depends on, so open pages
/// and kept tabs would otherwise keep the old words. Their state is kept.
class JovxRebuildOnLanguageChange extends StatefulWidget {
  const JovxRebuildOnLanguageChange({super.key, required this.language, required this.child});

  final JovxAppLanguage language;
  final Widget child;

  @override
  State<JovxRebuildOnLanguageChange> createState() => _JovxRebuildOnLanguageChangeState();
}

class _JovxRebuildOnLanguageChangeState extends State<JovxRebuildOnLanguageChange> {
  @override
  void didUpdateWidget(JovxRebuildOnLanguageChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.language == widget.language) return;
    // Children cannot be visited during a build: do it right after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.visitChildElements(_markDirty);
    });
  }

  void _markDirty(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_markDirty);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
