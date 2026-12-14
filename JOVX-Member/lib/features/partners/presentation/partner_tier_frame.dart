import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/localization/jovx_partner_tier_strings.dart';
import '../domain/partner_directory.dart';

/// An ornate frame drawn over a partner's picture. The higher the tier, the
/// richer the frame: bronze is a single line with corner dots, silver a
/// double metallic line with corner diamonds, gold a thick metallic line with
/// a dotted inner line, curled corners and a crown. Regular partners have no
/// frame, so callers only build this for gold, silver and bronze.
///
/// Fill the picture's box with it (for example `Positioned.fill`) above the
/// picture and below its buttons; it never takes taps.
class PartnerTierFrame extends StatelessWidget {
  final PartnerTier tier;

  /// Corner radius of the picture's box, so the frame follows its shape.
  final double radius;

  const PartnerTierFrame({super.key, required this.tier, this.radius = 0});

  static String semanticLabel(PartnerTier tier) => switch (tier) {
    PartnerTier.gold => JovxPartnerTierStrings.gold,
    PartnerTier.silver => JovxPartnerTierStrings.silver,
    PartnerTier.bronze => JovxPartnerTierStrings.bronze,
  };

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Semantics(
      label: semanticLabel(tier),
      child: CustomPaint(
        key: ValueKey('partner-tier-frame-${tier.name}'),
        painter: PartnerTierFramePainter(tier, radius: radius),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

/// Draws [PartnerTierFrame]. Public for golden-free painting tests.
class PartnerTierFramePainter extends CustomPainter {
  final PartnerTier tier;
  final double radius;

  const PartnerTierFramePainter(this.tier, {this.radius = 0});

  static const bronze = Color(0xFFB3713F);
  static const silverLine = Color(0xFF9AA4AD);
  static const goldLine = Color(0xFFC9A227);
  static const goldDark = Color(0xFF8A6A0F);
  static const goldLight = Color(0xFFFFF1B8);

  static const _goldStops = [
    goldLight,
    Color(0xFFD4AF37),
    goldDark,
    Color(0xFFE8C66B),
    Color(0xFFB8901E),
  ];
  static const _silverStops = [
    Color(0xFFF4F6F8),
    Color(0xFFA9B2BA),
    Color(0xFF6F7A83),
    Color(0xFFD6DCE1),
  ];

  /// How much bigger than the small-card design the ornaments are drawn on a
  /// picture of [size].
  static double ornamentScale(Size size) =>
      (size.shortestSide / 110).clamp(.8, 1.4);

  /// How far down from the top of a picture of [size] the gold crown reaches,
  /// so a badge can sit below it.
  static double crownBottom(Size size) => 14 * ornamentScale(size);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // The designs were drawn on a 110 px tall picture; bigger pictures get
    // slightly bigger ornaments, never smaller than on a small card.
    final s = ornamentScale(size);
    final rect = Offset.zero & size;
    switch (tier) {
      case PartnerTier.bronze:
        _bronze(canvas, rect, s);
      case PartnerTier.silver:
        _silver(canvas, rect, s);
      case PartnerTier.gold:
        _gold(canvas, rect, s);
    }
  }

  RRect _inset(Rect rect, double by, double cornerRadius) => RRect.fromRectAndRadius(
    rect.deflate(by),
    Radius.circular(math.max(0, math.max(cornerRadius, radius - by))),
  );

  Shader _metal(Rect rect, List<Color> colors) {
    final stops = colors.length == 5
        ? const [0.0, .3, .55, .8, 1.0]
        : const [0.0, .4, .7, 1.0];
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
      stops: stops,
    ).createShader(rect);
  }

  void _bronze(Canvas canvas, Rect rect, double s) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..color = bronze;
    final inset = 4 * s;
    canvas.drawRRect(_inset(rect, inset, 10 * s), line);
    final dot = Paint()..color = bronze;
    final r = rect.deflate(inset);
    for (final corner in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      canvas.drawCircle(corner, 3.5 * s, dot);
    }
  }

  void _silver(Canvas canvas, Rect rect, double s) {
    final metal = _metal(rect, _silverStops);
    canvas.drawRRect(
      _inset(rect, 3 * s, 10 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5 * s
        ..shader = metal,
    );
    canvas.drawRRect(
      _inset(rect, 9 * s, 6 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1 * s
        ..color = silverLine,
    );
    // A diamond on each corner, its centre on the outer line.
    final diamond = Path()
      ..moveTo(0, 9)
      ..lineTo(9, 0)
      ..lineTo(18, 9)
      ..lineTo(9, 18)
      ..close();
    final hole = Path()
      ..moveTo(9, 4)
      ..lineTo(14, 9)
      ..lineTo(9, 14)
      ..lineTo(4, 9)
      ..close();
    final fill = Paint()..shader = _metal(const Rect.fromLTWH(0, 0, 18, 18), _silverStops);
    final white = Paint()..color = Colors.white;
    for (final (x, y, sx, sy) in _corners(rect, -2 * s)) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(sx * s, sy * s);
      canvas.drawPath(diamond, fill);
      canvas.drawPath(hole, white);
      canvas.restore();
    }
  }

  void _gold(Canvas canvas, Rect rect, double s) {
    final metal = _metal(rect, _goldStops);
    canvas.drawRRect(
      _inset(rect, 3 * s, 10 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * s
        ..shader = metal,
    );
    _dotted(canvas, _inset(rect, 10 * s, 6 * s), s);

    final curl = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..shader = _metal(const Rect.fromLTWH(0, 0, 38, 38), _goldStops);
    final knob = Paint()..shader = _metal(const Rect.fromLTWH(0, 0, 38, 38), _goldStops);
    for (final (x, y, sx, sy) in _corners(rect, 4 * s)) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(sx * s, sy * s);
      canvas.drawPath(_flourish, curl);
      canvas.drawCircle(const Offset(12, 12), 3, knob);
      canvas.restore();
    }
    _crown(canvas, rect, s);
  }

  /// The four corners as (x, y, x direction, y direction), [inset] inside.
  static List<(double, double, double, double)> _corners(Rect rect, double inset) => [
    (rect.left + inset, rect.top + inset, 1, 1),
    (rect.right - inset, rect.top + inset, -1, 1),
    (rect.left + inset, rect.bottom - inset, 1, -1),
    (rect.right - inset, rect.bottom - inset, -1, -1),
  ];

  /// One gold corner, drawn for the top left corner on a 38 px square.
  static final Path _flourish = Path()
    ..moveTo(2, 30)
    ..cubicTo(2, 12, 12, 2, 30, 2)
    ..moveTo(8, 24)
    ..cubicTo(8, 14, 14, 8, 24, 8)
    ..moveTo(30, 2)
    ..cubicTo(36, 2, 38, 8, 33, 10)
    ..cubicTo(29, 11, 28, 6, 31, 6)
    ..moveTo(2, 30)
    ..cubicTo(2, 36, 8, 38, 10, 33)
    ..cubicTo(11, 29, 6, 28, 6, 31);

  void _dotted(Canvas canvas, RRect rrect, double s) {
    final dots = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * s
      ..strokeCap = StrokeCap.round
      ..color = goldLine;
    final step = 4 * s;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += step) {
        canvas.drawPath(metric.extractPath(d, d + .01), dots);
      }
    }
  }

  void _crown(Canvas canvas, Rect rect, double s) {
    canvas.save();
    canvas.translate(rect.center.dx - 13 * s, rect.top);
    canvas.scale(s);
    final crown = Path()
      ..moveTo(2, 14)
      ..lineTo(6, 4)
      ..lineTo(13, 10)
      ..lineTo(20, 4)
      ..lineTo(24, 14)
      ..close();
    canvas.drawPath(
      crown,
      Paint()..shader = _metal(const Rect.fromLTWH(0, 0, 26, 14), _goldStops),
    );
    canvas.drawPath(
      crown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = goldDark,
    );
    final jewel = Paint()..color = goldLight;
    for (final at in const [Offset(6, 4), Offset(13, 10), Offset(20, 4)]) {
      canvas.drawCircle(at, 1.8, jewel);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PartnerTierFramePainter old) =>
      old.tier != tier || old.radius != radius;
}
