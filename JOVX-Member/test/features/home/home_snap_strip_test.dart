import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_snap_strip.dart';

const _width = 150.0;
const _step = _width + HomeSnapStrip.spacing;

Widget _strip(
  int count, {
  int? itemsPerSwipe,
  TextDirection direction = TextDirection.rtl,
}) => MaterialApp(
  home: Directionality(
    textDirection: direction,
    child: Scaffold(
      body: Center(
        child: SizedBox(
          // Two cards and a bit.
          width: 340,
          child: itemsPerSwipe == null
              ? HomeSnapStrip(
                  itemWidth: _width,
                  children: [
                    for (var i = 0; i < count; i++)
                      SizedBox(height: 40, key: Key('c$i')),
                  ],
                )
              : HomeSnapStrip(
                  itemWidth: _width,
                  itemsPerSwipe: itemsPerSwipe,
                  children: [
                    for (var i = 0; i < count; i++)
                      SizedBox(height: 40, key: Key('c$i')),
                  ],
                ),
        ),
      ),
    ),
  ),
);

void main() {
  ScrollPosition position(WidgetTester t) => t
      .state<ScrollableState>(
        find.descendant(
          of: find.byKey(const Key('home-discounts-strip')),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  Finder activeDot(int index) =>
      find.byKey(Key('home-strip-dot-active-$index'));

  test('a swipe moves at least one card', () {
    expect(
      () => HomeSnapStrip(itemWidth: _width, itemsPerSwipe: 0, children: []),
      throwsAssertionError,
    );
  });

  for (final direction in TextDirection.values) {
    testWidgets('by default every swipe moves one card, $direction', (t) async {
      await t.pumpWidget(_strip(8, direction: direction));
      await t.pumpAndSettle();
      final strip = find.byKey(const Key('home-discounts-strip'));
      final forward = direction == TextDirection.rtl ? 1.0 : -1.0;
      // Eight cards, two and a bit visible: seven places to rest.
      expect(activeDot(0), findsOneWidget);
      expect(find.byKey(const Key('home-strip-dot-6')), findsOneWidget);
      expect(find.byKey(const Key('home-strip-dot-7')), findsNothing);

      await t.drag(strip, Offset(forward * (_step / 2 + 20), 0));
      await t.pumpAndSettle();
      expect(position(t).pixels, closeTo(_step, 1));
      expect(activeDot(1), findsOneWidget);

      await t.fling(strip, Offset(forward * 60, 0), 800);
      await t.pumpAndSettle();
      expect(position(t).pixels, closeTo(_step * 2, 1));
      expect(activeDot(2), findsOneWidget);

      await t.fling(strip, Offset(forward * -60, 0), 800);
      await t.pumpAndSettle();
      expect(position(t).pixels, closeTo(_step, 1));

      await t.drag(strip, Offset(forward * 3000, 0));
      await t.pumpAndSettle();
      expect(position(t).pixels, closeTo(position(t).maxScrollExtent, 1));
      expect(activeDot(6), findsOneWidget);
    });

    testWidgets('three cards swipe at a time, $direction', (t) async {
      await t.pumpWidget(_strip(8, itemsPerSwipe: 3, direction: direction));
      await t.pumpAndSettle();
      final strip = find.byKey(const Key('home-discounts-strip'));
      final forward = direction == TextDirection.rtl ? 1.0 : -1.0;
      // Eight cards, two and a bit visible, three per swipe: 0, 3 and the end.
      expect(find.byKey(const Key('home-strip-dot-2')), findsOneWidget);
      expect(find.byKey(const Key('home-strip-dot-3')), findsNothing);

      await t.fling(strip, Offset(forward * 60, 0), 6000);
      await t.pumpAndSettle();
      expect(position(t).pixels, closeTo(_step * 3, 1));
      expect(activeDot(1), findsOneWidget);
    });
  }
}
