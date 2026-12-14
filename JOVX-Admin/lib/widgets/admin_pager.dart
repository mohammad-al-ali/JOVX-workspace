import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';
import 'admin_common_strings.dart';

/// The one pagination look: previous / page number / next.
///
/// [page] is 1-based. Previous is disabled on the first page, next when
/// [hasNext] is false, and both while [busy] (a page is loading). The pager
/// renders nothing when there is a single page (`page <= 1 && !hasNext`).
/// The arrows follow the reading direction: in RTL previous is on the right.
class AdminPager extends StatelessWidget {
  const AdminPager({
    super.key,
    required this.page,
    required this.hasNext,
    required this.onPrevious,
    required this.onNext,
    this.busy = false,
    this.padding = const EdgeInsetsDirectional.symmetric(
      vertical: AdminSpace.xs,
    ),
  });

  final int page;
  final bool hasNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool busy;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (page <= 1 && !hasNext) return const SizedBox.shrink();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          _PagerButton(
            tooltip: AdminCommonStrings.previous,
            icon: rtl ? Icons.chevron_right : Icons.chevron_left,
            onPressed: page > 1 && !busy ? onPrevious : null,
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                AdminCommonStrings.page(page),
                textAlign: TextAlign.center,
                style: AdminText.bodyStrong,
              ),
            ),
          ),
          _PagerButton(
            tooltip: AdminCommonStrings.next,
            icon: rtl ? Icons.chevron_left : Icons.chevron_right,
            onPressed: hasNext && !busy ? onNext : null,
          ),
        ],
      ),
    );
  }
}

class _PagerButton extends StatelessWidget {
  const _PagerButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(minimumSize: const Size.square(48)),
    icon: Icon(icon),
  );
}
