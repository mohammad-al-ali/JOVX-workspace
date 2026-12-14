import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../design/jovx_component_metrics.dart';

/// Gives a small control a touch area of at least [minSize] (48 by default)
/// without changing its size or position: the child keeps the layout size it
/// asks for, and a tap that lands in the margin around it, up to [minSize],
/// goes to the child.
///
/// The margin only exists where the ancestors have room: an ancestor
/// hit-tests only inside its own bounds, so a control at the very edge of its
/// parent gets no margin on that side. Put this widget outside a `Tooltip`,
/// `Semantics` or `MouseRegion` that wraps the control: those are as small as
/// the control and would cut the margin off.
class JovxMinTapTarget extends SingleChildRenderObjectWidget {
  const JovxMinTapTarget({
    super.key,
    this.minSize = JovxComponentMetrics.touchTarget,
    required Widget super.child,
  });

  final double minSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMinTapTarget(minSize);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMinTapTarget renderObject,
  ) => renderObject.minSize = minSize;
}

class _RenderMinTapTarget extends RenderProxyBox {
  _RenderMinTapTarget(this.minSize);

  // Only hit testing reads it: no relayout or repaint is needed.
  double minSize;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final target = child;
    // A collapsed child has nothing to hand a tap to.
    if (target == null || size.isEmpty) return false;

    final slopX = math.max(0.0, (minSize - size.width) / 2);
    final slopY = math.max(0.0, (minSize - size.height) / 2);
    final inMargin =
        position.dx >= -slopX &&
        position.dx < size.width + slopX &&
        position.dy >= -slopY &&
        position.dy < size.height + slopY;
    if (!inMargin) return false;

    // Hand the child the nearest point inside its own bounds.
    final inside = Offset(
      position.dx.clamp(0.0, size.width - 0.01),
      position.dy.clamp(0.0, size.height - 0.01),
    );
    if (!target.hitTest(result, position: inside)) return false;
    result.add(BoxHitTestEntry(this, inside));
    return true;
  }
}
