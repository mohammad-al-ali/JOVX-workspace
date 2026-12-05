import 'package:flutter/material.dart';
import '../brand/jovx_mark.dart';
import '../design/jovx_colors.dart';

/// The green brand gradient shared by the header panels.
const jovxBrandGradient = LinearGradient(
  begin: Alignment.topRight, end: Alignment.bottomLeft,
  colors: [Color(0xFF207A59), JovxColors.evergreen, Color(0xFF092C27)],
  stops: [0, .58, 1],
);

/// Shared green header surface. Artwork never intercepts taps or semantics.
class JovxBrandPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  const JovxBrandPanel({super.key, required this.child, this.gradient,
    this.padding = const EdgeInsets.all(22)});

  @override
  Widget build(BuildContext context) => Material(
    color: JovxColors.evergreen,
    borderRadius: BorderRadius.circular(26),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: BoxDecoration(gradient: gradient ?? jovxBrandGradient),
      child: Stack(children: [
        const Positioned.fill(child: JovxBrandArtwork()),
        Padding(padding: padding, child: child),
      ]),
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
      child: LayoutBuilder(builder: (context, constraints) {
        final markSize = (constraints.maxWidth * 1.15)
            .clamp(320.0, 460.0).toDouble();
        return Stack(children: [
          Positioned(left: -markSize * .23, top: -markSize * .16,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Colors.white, Colors.white, Colors.transparent],
                stops: [0, .35, 1],
              ).createShader(bounds),
              child: Opacity(opacity: .085,
                child: Transform.rotate(angle: -.12,
                  child: JovxMark(size: markSize, monochrome: true,
                    monochromeColor: JovxColors.mint))),
            )),
        ]);
      }),
    ),
  );
}
