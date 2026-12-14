import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_component_metrics.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_brand_panel.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_min_tap_target.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_v3_chrome.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );

  Widget v3(VoidCallback onTap) => JovxV3CircleAction(
    tooltip: 'حسابي',
    onPressed: onTap,
    child: const Icon(Icons.person_outline),
  );

  Widget brand(VoidCallback onTap) => JovxBrandCircleButton(
    tooltip: 'رجوع',
    onPressed: onTap,
    child: const Icon(Icons.arrow_back),
  );

  final cases = <String, (Widget Function(VoidCallback), Finder)>{
    'JovxV3CircleAction': (v3, find.byType(JovxV3CircleAction)),
    'JovxBrandCircleButton': (brand, find.byType(JovxBrandCircleButton)),
  };

  for (final entry in cases.entries) {
    final (build, button) = entry.value;
    group(entry.key, () {
      testWidgets('keeps its 40x40 size', (tester) async {
        await pump(tester, build(() {}));

        // The ink circle, not the hit area, defines the layout size.
        expect(tester.getSize(button), const Size(40, 40));
      });

      testWidgets('takes a tap up to 48 px wide and 48 px high', (
        tester,
      ) async {
        var taps = 0;
        await pump(tester, build(() => taps++));
        final center = tester.getCenter(button);
        const reach = JovxComponentMetrics.touchTarget / 2;

        // Inside the 48 box, outside the 40 circle: each side.
        for (final offset in const [
          Offset(reach - 1, 0),
          Offset(-(reach - 1), 0),
          Offset(0, reach - 1),
          Offset(0, -(reach - 1)),
        ]) {
          await tester.tapAt(center + offset);
          await tester.pump();
        }
        expect(taps, 4);

        // Beyond 48: not ours.
        for (final offset in const [
          Offset(reach + 2, 0),
          Offset(-(reach + 2), 0),
          Offset(0, reach + 2),
          Offset(0, -(reach + 2)),
        ]) {
          await tester.tapAt(center + offset);
          await tester.pump();
        }
        expect(taps, 4);
      });

      testWidgets('a tap in the middle fires once', (tester) async {
        var taps = 0;
        await pump(tester, build(() => taps++));

        await tester.tap(button);
        await tester.pump();

        expect(taps, 1);
      });
    });
  }

  testWidgets('in a header slot the button still sits where it did and takes '
      'taps above and below it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: JovxV3BrandRow(start: v3(() => taps++)),
            ),
          ),
        ),
      ),
    );

    final circle = find.byType(JovxV3CircleAction);
    final rect = tester.getRect(circle);
    expect(rect.size, const Size(40, 40));
    // RTL: the start slot is at the right edge of the 18 px page padding.
    expect(rect.right, 800 - 18);
    // The row is 64 high: the circle is centred in it.
    expect(
      rect.center.dy - tester.getRect(find.byType(JovxV3BrandRow)).center.dy,
      0,
    );

    await tester.tapAt(rect.center + const Offset(0, 23));
    await tester.tapAt(rect.center + const Offset(0, -23));
    await tester.pump();
    expect(taps, 2);
  });

  testWidgets('JovxMinTapTarget only widens the touch area, never the size', (
    tester,
  ) async {
    var taps = 0;
    await pump(
      tester,
      JovxMinTapTarget(
        minSize: 60,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox.square(key: Key('small'), dimension: 20),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(const Key('small'))), const Size(20, 20));
    final center = tester.getCenter(find.byKey(const Key('small')));
    await tester.tapAt(center + const Offset(29, 0));
    await tester.tapAt(center + const Offset(0, -29));
    await tester.pump();
    expect(taps, 2);

    await tester.tapAt(center + const Offset(31, 0));
    await tester.pump();
    expect(taps, 2);
  });

  testWidgets('a zero-size child is neither hit nor a crash in the margin', (
    tester,
  ) async {
    var taps = 0;
    await pump(
      tester,
      JovxMinTapTarget(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox.shrink(key: Key('collapsed')),
        ),
      ),
    );

    final at = tester.getCenter(find.byKey(const Key('collapsed')));
    await tester.tapAt(at);
    await tester.tapAt(at + const Offset(10, 0));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(taps, 0);
  });

  testWidgets('a child collapsed in one direction is not hit either', (
    tester,
  ) async {
    var taps = 0;
    await pump(
      tester,
      JovxMinTapTarget(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox(key: Key('flat'), width: 30, height: 0),
        ),
      ),
    );

    final at = tester.getCenter(find.byKey(const Key('flat')));
    await tester.tapAt(at + const Offset(0, 5));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(taps, 0);
  });
}
