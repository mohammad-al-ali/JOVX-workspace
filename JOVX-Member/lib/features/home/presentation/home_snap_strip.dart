import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import 'home_redesign_widgets.dart';
import '../../../core/localization/jovx_l10n.dart';

/// Equal-width cards swiped sideways, by finger or mouse. Every swipe comes to
/// rest on the leading edge of a card, [itemsPerSwipe] cards after the last
/// rest position (one card by default), or on the end of the strip. The dots
/// underneath show which rest position this is; one rest position has no dots.
class HomeSnapStrip extends StatefulWidget {
  static const spacing = 10.0;

  final double itemWidth;
  final List<Widget> children;

  /// How many cards one swipe moves: the rest positions are every this many
  /// cards, and a fling moves exactly one rest position. The last rest
  /// position is always the end of the strip.
  final int itemsPerSwipe;

  /// Key of the scrolling row, for tests that drag it.
  final Key scrollKey;

  const HomeSnapStrip({
    super.key,
    required this.itemWidth,
    required this.children,
    this.itemsPerSwipe = 1,
    this.scrollKey = const Key('home-discounts-strip'),
  }) : assert(itemsPerSwipe >= 1);

  @override
  State<HomeSnapStrip> createState() => _HomeSnapStripState();
}

class _HomeSnapStripState extends State<HomeSnapStrip> {
  final _scroll = ScrollController();

  /// Rest positions, and the one being shown. One position needs no dots.
  int _stops = 1;
  int _current = 0;

  /// The distance between two rest positions: `itemsPerSwipe` cards and their
  /// gaps.
  double get _extent =>
      widget.itemsPerSwipe * (widget.itemWidth + HomeSnapStrip.spacing);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool _measure(ScrollMetrics metrics) {
    final end = metrics.maxScrollExtent;
    // The last position is the end of the strip, which need not be a whole
    // step away from the one before.
    final stops = end <= 1 ? 1 : (end / _extent - .01).ceil() + 1;
    final current = stops > 1 && metrics.pixels >= end - 1
        ? stops - 1
        : (metrics.pixels / _extent).round().clamp(0, stops - 1);
    if (stops != _stops || current != _current) {
      setState(() {
        _stops = stops;
        _current = current;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _measure(n.metrics),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) => _measure(n.metrics),
          child: ScrollConfiguration(
            // A mouse drags the strip too, as in a browser.
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
              dragDevices: PointerDeviceKind.values.toSet(),
            ),
            child: SingleChildScrollView(
              key: widget.scrollKey,
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              physics: _SnapPhysics(_extent),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < widget.children.length; i++) ...[
                    if (i > 0) const SizedBox(width: HomeSnapStrip.spacing),
                    SizedBox(
                      width: widget.itemWidth,
                      child: widget.children[i],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      if (_stops > 1)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Semantics(
            label: jovxL10n.homeStripPosition(_current + 1, _stops),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _stops; i++)
                  AnimatedContainer(
                    key: Key(
                      i == _current
                          ? 'home-strip-dot-active-$i'
                          : 'home-strip-dot-$i',
                    ),
                    duration: const Duration(milliseconds: 200),
                    width: i == _current ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    decoration: BoxDecoration(
                      color: i == _current
                          ? homeCardForest
                          : const Color(0xFFD9CFB6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Ends every swipe on a rest position (a card's leading edge, every `extent`
/// pixels), or on the end of the strip.
class _SnapPhysics extends ScrollPhysics {
  final double extent;
  const _SnapPhysics(this.extent, {super.parent});

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(extent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Past either edge the platform's own spring brings it back.
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final before = (position.pixels / extent).floor() * extent;
    final after = math.min(before + extent, position.maxScrollExtent);
    final double target;
    if (velocity > tolerance.velocity) {
      target = after;
    } else if (velocity < -tolerance.velocity) {
      target = before;
    } else {
      target = position.pixels - before < after - position.pixels
          ? before
          : after;
    }
    final goal = target.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((goal - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      goal,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
