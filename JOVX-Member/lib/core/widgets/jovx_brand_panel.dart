import 'package:flutter/material.dart';
import '../brand/jovx_mark.dart';
import '../design/jovx_colors.dart';
import 'jovx_member_bar.dart';
import 'jovx_min_tap_target.dart';

/// The green brand gradient shared by the header panels.
const jovxBrandGradient = LinearGradient(
  begin: Alignment.topRight,
  end: Alignment.bottomLeft,
  colors: [
    JovxColors.brandGreenLight,
    JovxColors.evergreen,
    JovxColors.brandGreenDeep,
  ],
  stops: [0, .58, 1],
);

/// Shared green header surface. Artwork never intercepts taps or semantics.
class JovxBrandPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;

  /// Edge-to-edge at the top of a page, like the Home card: only the bottom
  /// corners are rounded.
  final bool fullBleed;
  const JovxBrandPanel({
    super.key,
    required this.child,
    this.gradient,
    this.padding = const EdgeInsets.all(22),
    this.fullBleed = false,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: JovxColors.evergreen,
    borderRadius: fullBleed
        ? const BorderRadius.vertical(bottom: Radius.circular(32))
        : BorderRadius.circular(26),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: BoxDecoration(gradient: gradient ?? jovxBrandGradient),
      child: Stack(
        children: [
          const Positioned.fill(child: JovxBrandArtwork()),
          Padding(padding: padding, child: child),
        ],
      ),
    ),
  );
}

const _cream = JovxColors.brandCream;

/// The green head of a page in the Home style (owner request 2026-12-13): it
/// runs under the status bar, edge to edge, with only its bottom corners
/// rounded. The page's top bar is not inside it: the member bar is pinned over
/// it ([JovxBarOverGreen], owner request 2026-12-15), and the head only keeps
/// the room under it ([jovxMemberBarHeight]) so its height and content are
/// unchanged. Put it first in the page, outside any horizontal padding, inside
/// a [JovxBarOverGreen], and keep the page's own top SafeArea off.
/// The height of the green head of a page below the status bar: the height
/// of the Home savings card, so every green head is the same size as Home's
/// (owner request 2026-12-14). Home itself keeps its own height. A head with
/// less content is centred in it; larger text can still grow it.
const double jovxBrandTopPanelHeight = 341;

class JovxBrandTopPanel extends StatelessWidget {
  final Widget child;

  /// Only as tall as its content, for a page whose own list matters more than
  /// its head; otherwise every page's head has the same least height.
  final bool compact;
  const JovxBrandTopPanel({
    super.key,
    required this.child,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) => JovxBrandPanel(
    fullBleed: true,
    padding: EdgeInsets.fromLTRB(
      18,
      MediaQuery.paddingOf(context).top,
      18,
      _bottomPadding,
    ),
    child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: compact ? 0 : jovxBrandTopPanelHeight - _bottomPadding,
        ),
        child: Column(
          // The room for the bar stays on top; the content is centred in what
          // is left.
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: jovxMemberBarHeight),
            child,
            const SizedBox(height: 6),
          ],
        ),
      ),
  );

  static const double _bottomPadding = 16;
}

/// A round cream-on-green button for the green bar, the twin of the
/// account button on the Home panel.
class JovxBrandCircleButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;
  const JovxBrandCircleButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  // The circle stays 40; the touch area is 48. The tap target is outside the
  // tooltip: its own hit test would otherwise stop at the 40 box.
  @override
  Widget build(BuildContext context) => JovxMinTapTarget(
    child: Tooltip(
      message: tooltip,
      child: Material(
        color: JovxColors.brandCreamFill,
        shape: const CircleBorder(
          side: BorderSide(color: JovxColors.brandCreamRing),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 40,
            child: Center(
              child: IconTheme(
                data: const IconThemeData(color: _cream, size: 22),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The large, faint, tilted JOVX mark that fades out from the top-left corner
/// of a green panel. Fills its parent; never takes taps or semantics.
class JovxBrandArtwork extends StatelessWidget {
  const JovxBrandArtwork({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final markSize = (constraints.maxWidth * 1.15)
              .clamp(320.0, 460.0)
              .toDouble();
          return Stack(
            children: [
              Positioned(
                left: -markSize * .23,
                top: -markSize * .16,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.white, Colors.white, Colors.transparent],
                    stops: [0, .35, 1],
                  ).createShader(bounds),
                  child: Opacity(
                    opacity: .085,
                    child: Transform.rotate(
                      angle: -.12,
                      child: JovxMark(
                        size: markSize,
                        monochrome: true,
                        monochromeColor: JovxColors.mint,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
