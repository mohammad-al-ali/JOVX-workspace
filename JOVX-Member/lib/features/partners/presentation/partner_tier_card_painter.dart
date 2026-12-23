import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/localization/jovx_partner_tier_strings.dart';
import '../domain/partner_directory.dart';

/// The colours and proportions of one tier's card (owner's design,
/// 2026-12-15): a metal frame round the picture and a metal panel under it.
/// The lengths are those of a card 170 wide.
class PartnerTierMetal {
  /// The frame, from the top left corner to the bottom right one.
  final List<Color> frame;

  /// The panel under the picture, from left to right.
  final List<Color> panel;

  /// The bright edge, the dark hairline, and the tier's name on its tab.
  final Color light;
  final Color edge;
  final Color label;

  /// Text on the panel that is quieter than the partner's name.
  final Color muted;

  /// How far the seam dips to its middle.
  final double dip;
  final double tabHeight;
  final double tabHalfWidth;

  /// The height of the bar the tab hangs from; 0 for none.
  final double bar;

  /// The thickness of the frame.
  final double rim;

  const PartnerTierMetal._({
    required this.frame,
    required this.panel,
    required this.light,
    required this.edge,
    required this.label,
    required this.muted,
    required this.dip,
    required this.tabHeight,
    required this.tabHalfWidth,
    required this.bar,
    required this.rim,
  });

  static const gold = PartnerTierMetal._(
    frame: [
      Color(0xFFFBE7A1),
      Color(0xFFE0B23C),
      Color(0xFFB07F16),
      Color(0xFFF7E3A0),
      Color(0xFFC79A2B),
    ],
    panel: [
      Color(0xFFFFEFB2),
      Color(0xFFF0CD62),
      Color(0xFFE2B546),
      Color(0xFFF8E08A),
      Color(0xFFD0A740),
    ],
    light: Color(0xFFFFF3C4),
    edge: Color(0xFF7A5A0E),
    label: Color(0xFFF9DF8B),
    muted: Color(0xFF574408),
    dip: 13,
    tabHeight: 21,
    tabHalfWidth: 37,
    bar: 5.5,
    rim: 4.8,
  );

  static const silver = PartnerTierMetal._(
    frame: [
      Color(0xFFF6F8FA),
      Color(0xFFB9C0C9),
      Color(0xFF7F8893),
      Color(0xFFF2F4F7),
      Color(0xFFA5ADB7),
    ],
    panel: [
      Color(0xFFFAFBFC),
      Color(0xFFD3D8E0),
      Color(0xFFC6CCD5),
      Color(0xFFF2F4F7),
      Color(0xFFB9C0C9),
    ],
    light: Color(0xFFFFFFFF),
    edge: Color(0xFF59626D),
    label: Color(0xFFF1F4F7),
    muted: Color(0xFF444C56),
    dip: 8.5,
    tabHeight: 19,
    tabHalfWidth: 33,
    bar: 3.8,
    rim: 3.8,
  );

  static const bronze = PartnerTierMetal._(
    frame: [
      Color(0xFFF6C9A0),
      Color(0xFFCB8650),
      Color(0xFF8A4E24),
      Color(0xFFF3CDAE),
      Color(0xFFB87443),
    ],
    panel: [
      Color(0xFFFCE0C5),
      Color(0xFFE6AE80),
      Color(0xFFD99E6C),
      Color(0xFFF4CBA6),
      Color(0xFFCD9461),
    ],
    light: Color(0xFFFFE3CB),
    edge: Color(0xFF6B3A18),
    label: Color(0xFFF8CFA9),
    muted: Color(0xFF512A0E),
    dip: 4.5,
    tabHeight: 18,
    tabHalfWidth: 30,
    bar: 0,
    rim: 3.2,
  );

  /// What a screen reader says for a tier's card.
  static String semanticLabel(PartnerTier tier) => switch (tier) {
    PartnerTier.gold => JovxPartnerTierStrings.gold,
    PartnerTier.silver => JovxPartnerTierStrings.silver,
    PartnerTier.bronze => JovxPartnerTierStrings.bronze,
  };

  static PartnerTierMetal of(PartnerTier tier) => switch (tier) {
    PartnerTier.gold => gold,
    PartnerTier.silver => silver,
    PartnerTier.bronze => bronze,
  };
}

/// Where the parts of a tier card are, for a card of [size] whose picture is
/// [pictureHeight] high, as on every partner card.
class PartnerTierCardGeometry {
  final Size size;
  final double pictureHeight;
  final PartnerTierMetal metal;

  const PartnerTierCardGeometry(this.size, this.pictureHeight, this.metal);

  double get scale => (size.width / 170).clamp(.8, 1.6);

  /// The frame round the picture. The tab's bar stands a little above it.
  Rect get frame => Rect.fromLTRB(
    3.5 * scale,
    4.5 * scale,
    size.width - 3.5 * scale,
    size.height - 3 * scale,
  );

  double get radius => 20 * scale;

  /// The panel is a little wider than the frame, as in the design.
  Rect get panel =>
      Rect.fromLTRB(2 * scale, frame.top, size.width - 2 * scale, frame.bottom);

  double get seamMiddle => pictureHeight - 2 * scale;
  double get seamSide => seamMiddle - metal.dip * scale;

  /// The seam's height at [x].
  double seamAt(double x) {
    final half = panel.width / 2;
    final away = ((x - size.width / 2).abs() / half).clamp(0.0, 1.0);
    return seamMiddle - metal.dip * scale * away;
  }

  Path get seam => Path()
    ..moveTo(panel.left, seamSide)
    ..lineTo(size.width / 2, seamMiddle)
    ..lineTo(panel.right, seamSide);

  Path get panelShape {
    final r = Radius.circular(radius + 1.5 * scale);
    return Path()
      ..moveTo(panel.left, seamSide)
      ..lineTo(size.width / 2, seamMiddle)
      ..lineTo(panel.right, seamSide)
      ..lineTo(panel.right, panel.bottom - r.y)
      ..arcToPoint(Offset(panel.right - r.x, panel.bottom), radius: r)
      ..lineTo(panel.left + r.x, panel.bottom)
      ..arcToPoint(Offset(panel.left, panel.bottom - r.y), radius: r)
      ..close();
  }

  /// The tier's tab at the top of the frame.
  Rect get tab => Rect.fromLTRB(
    size.width / 2 - metal.tabHalfWidth * scale,
    frame.top,
    size.width / 2 + metal.tabHalfWidth * scale,
    frame.top + metal.tabHeight * scale,
  );

  Path get tabShape {
    final t = tab;
    final slope = 4 * scale, r = 7 * scale, soft = 2 * scale;
    return Path()
      ..moveTo(t.left, t.top)
      ..lineTo(t.left + slope, t.bottom - r)
      ..quadraticBezierTo(
        t.left + slope + soft,
        t.bottom,
        t.left + slope + r,
        t.bottom,
      )
      ..lineTo(t.right - slope - r, t.bottom)
      ..quadraticBezierTo(
        t.right - slope - soft,
        t.bottom,
        t.right - slope,
        t.bottom - r,
      )
      ..lineTo(t.right, t.top)
      ..close();
  }

  /// What can be seen of the picture: the inside of the frame. The panel
  /// covers what is under the seam.
  RRect get picture => RRect.fromRectAndRadius(
    frame.deflate(metal.rim * scale * .6),
    Radius.circular(radius - metal.rim * scale * .6),
  );
}

/// Cuts the picture to the inside of the frame.
class PartnerTierPictureClipper extends CustomClipper<RRect> {
  final PartnerTierCardGeometry geometry;
  const PartnerTierPictureClipper(this.geometry);

  @override
  RRect getClip(Size size) => geometry.picture;

  @override
  bool shouldReclip(PartnerTierPictureClipper old) =>
      old.geometry.size != geometry.size ||
      old.geometry.metal != geometry.metal ||
      old.geometry.pictureHeight != geometry.pictureHeight;
}

/// The soft light (gold) or shadow round the card, under everything.
class PartnerTierGlowPainter extends CustomPainter {
  final PartnerTier tier;
  const PartnerTierGlowPainter(this.tier);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final s = (size.width / 170).clamp(.8, 1.6);
    final gold = tier == PartnerTier.gold;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(3 * s, 6 * s, size.width - 3 * s, size.height - 3 * s),
        Radius.circular(21 * s),
      ),
      Paint()
        ..color = gold ? const Color(0x80E0B23C) : const Color(0x38101820)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          (gold ? 3.5 : 2.2) * s,
        ),
    );
  }

  @override
  bool shouldRepaint(PartnerTierGlowPainter old) => old.tier != tier;
}

/// The frame, the panel, the seam and the tab, over the picture.
class PartnerTierCardPainter extends CustomPainter {
  final PartnerTier tier;
  final double pictureHeight;

  const PartnerTierCardPainter(this.tier, {required this.pictureHeight});

  /// The dark green of the tab, the medallion and the discount.
  static const green = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1C6A50), Color(0xFF0B2A22)],
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final metal = PartnerTierMetal.of(tier);
    final g = PartnerTierCardGeometry(size, pictureHeight, metal);
    final s = g.scale;

    _frame(canvas, g, metal, s);
    _panel(canvas, g, metal, s);
    _seam(canvas, g, metal, s);
    _tab(canvas, g, metal, s);
    if (tier == PartnerTier.gold) {
      _medallion(canvas, g, metal, s);
      _sparkle(
        canvas,
        Offset(size.width - 18 * s, g.frame.top + 2.5 * s),
        5.5 * s,
      );
      _sparkle(
        canvas,
        Offset(size.width - 12 * s, g.seamMiddle + 5 * s),
        4 * s,
      );
      _sparkle(canvas, Offset(21 * s, g.panel.bottom - 12 * s), 4 * s);
    }
  }

  static Shader _metal(Rect rect, List<Color> colors, {bool across = false}) =>
      LinearGradient(
        begin: across ? Alignment.centerLeft : Alignment.topLeft,
        end: across ? Alignment.centerRight : Alignment.bottomRight,
        colors: colors,
        stops: const [0, .28, .5, .74, 1],
      ).createShader(rect);

  static Paint _line(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  static RRect _ring(PartnerTierCardGeometry g, double by) =>
      RRect.fromRectAndRadius(
        g.frame.deflate(by),
        Radius.circular(math.max(0, g.radius - by)),
      );

  void _frame(
    Canvas canvas,
    PartnerTierCardGeometry g,
    PartnerTierMetal m,
    double s,
  ) {
    final rim = m.rim * s;
    canvas.drawDRRect(
      _ring(g, 0),
      _ring(g, rim),
      Paint()..shader = _metal(g.frame, m.frame),
    );
    canvas.drawRRect(_ring(g, .25 * s), _line(m.edge, .5 * s));
    canvas.drawRRect(
      _ring(g, 1 * s),
      _line(m.light.withValues(alpha: .85), .7 * s),
    );
    canvas.drawRRect(
      _ring(g, rim),
      _line(m.edge.withValues(alpha: .8), .5 * s),
    );
    if (tier == PartnerTier.bronze) {
      canvas.drawRRect(
        _ring(g, rim + .7 * s),
        _line(m.light.withValues(alpha: .9), .8 * s),
      );
      return;
    }
    // A pale band, then a thin metal line inside the frame.
    canvas.drawRRect(
      _ring(g, rim + 1 * s),
      _line(m.light.withValues(alpha: .9), 1.4 * s),
    );
    canvas.drawRRect(_ring(g, rim + 2.2 * s), _line(m.frame[1], .6 * s));
  }

  void _panel(
    Canvas canvas,
    PartnerTierCardGeometry g,
    PartnerTierMetal m,
    double s,
  ) {
    final shape = g.panelShape;
    final rect = Rect.fromLTRB(
      g.panel.left,
      g.seamSide,
      g.panel.right,
      g.panel.bottom,
    );
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-1, -.7),
          end: const Alignment(1, .7),
          colors: m.panel,
          stops: const [0, .28, .5, .74, 1],
        ).createShader(rect),
    );

    // Beams of light, slanted.
    canvas.save();
    canvas.clipPath(shape);
    final lean = rect.height * .52;
    void beam(double from, double width, Color color) {
      final x = rect.left + rect.width * from;
      canvas.drawPath(
        Path()
          ..moveTo(x + lean, rect.top)
          ..lineTo(x + lean + width * s, rect.top)
          ..lineTo(x + width * s, rect.bottom)
          ..lineTo(x, rect.bottom)
          ..close(),
        Paint()..color = color,
      );
    }

    beam(.25, 27, Colors.white.withValues(alpha: .34));
    beam(.41, 8, m.frame[1].withValues(alpha: .38));
    beam(.46, 6, Colors.white.withValues(alpha: .28));
    canvas.restore();

    canvas.drawPath(shape, _line(m.edge.withValues(alpha: .75), .8 * s));
  }

  void _seam(
    Canvas canvas,
    PartnerTierCardGeometry g,
    PartnerTierMetal m,
    double s,
  ) {
    final width = (tier == PartnerTier.gold ? 3.2 : 2.0) * s;
    final rect = Rect.fromLTRB(
      g.panel.left,
      g.seamSide,
      g.panel.right,
      g.seamMiddle + width,
    );
    canvas.drawPath(
      g.seam.shift(Offset(0, 1.4 * s)),
      _line(const Color(0x40000000), width)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.2 * s),
    );
    canvas.drawPath(g.seam, _line(m.edge, width + 1 * s));
    canvas.drawPath(
      g.seam,
      _line(m.light, width)..shader = _metal(rect, m.frame, across: true),
    );
    canvas.drawPath(
      g.seam.shift(Offset(0, -width * .2)),
      _line(m.light.withValues(alpha: .9), width * .3),
    );
    if (tier == PartnerTier.gold) {
      // The second, thinner seam under the first.
      canvas.drawPath(
        g.seam.shift(Offset(0, width * .5 + 2.4 * s)),
        _line(m.light.withValues(alpha: .85), .9 * s),
      );
    }
  }

  void _tab(
    Canvas canvas,
    PartnerTierCardGeometry g,
    PartnerTierMetal m,
    double s,
  ) {
    final shape = g.tabShape, tab = g.tab;
    canvas.drawPath(
      shape.shift(Offset(0, 1.2 * s)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.4 * s),
    );
    canvas.drawPath(shape, _line(m.edge, 2.6 * s));
    canvas.drawPath(shape, _line(m.light, 1.9 * s));
    canvas.drawPath(shape, Paint()..shader = green.createShader(tab));

    if (m.bar > 0) {
      final top = g.frame.top - 4 * s;
      final bar = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          tab.left - 5 * s,
          top,
          tab.right + 5 * s,
          top + m.bar * s,
        ),
        Radius.circular(1.8 * s),
      );
      canvas.drawRRect(
        bar,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [m.light, m.frame[1], m.frame[2]],
          ).createShader(bar.outerRect),
      );
      canvas.drawRRect(bar, _line(m.edge, .5 * s));
    }
    if (tier == PartnerTier.gold) {
      final paint = Paint()..color = m.label;
      for (final x in [tab.left + 10.5 * s, tab.right - 10.5 * s]) {
        canvas.drawPath(_star4(Offset(x, tab.center.dy), 2.8 * s), paint);
      }
    }
  }

  void _medallion(
    Canvas canvas,
    PartnerTierCardGeometry g,
    PartnerTierMetal m,
    double s,
  ) {
    final at = Offset(g.size.width / 2, g.seamMiddle);
    Rect circle(double r) => Rect.fromCircle(center: at, radius: r * s);
    canvas.drawCircle(at, 7.4 * s, Paint()..color = m.edge);
    canvas.drawCircle(
      at,
      6.9 * s,
      Paint()..shader = _metal(circle(6.9), m.frame),
    );
    canvas.drawCircle(
      at,
      5.1 * s,
      Paint()..shader = green.createShader(circle(5.1)),
    );
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final r = (i.isEven ? 4.1 : 1.7) * s;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final p = at + Offset(math.cos(angle) * r, math.sin(angle) * r);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = m.label);
  }

  /// A star of four thin points.
  static Path _star4(Offset at, double r) {
    final k = r * .16;
    return Path()
      ..moveTo(at.dx, at.dy - r)
      ..quadraticBezierTo(at.dx + k, at.dy - k, at.dx + r, at.dy)
      ..quadraticBezierTo(at.dx + k, at.dy + k, at.dx, at.dy + r)
      ..quadraticBezierTo(at.dx - k, at.dy + k, at.dx - r, at.dy)
      ..quadraticBezierTo(at.dx - k, at.dy - k, at.dx, at.dy - r)
      ..close();
  }

  static void _sparkle(Canvas canvas, Offset at, double r) {
    canvas.drawCircle(
      at,
      r * .7,
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .4),
    );
    canvas.drawPath(_star4(at, r), Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(PartnerTierCardPainter old) =>
      old.tier != tier || old.pictureHeight != pictureHeight;
}
