import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_brand_stats.dart';
import 'package:jovx_flutter_clean/core/widgets/order_week_selector.dart';

/// Which way a directional Material icon is really drawn under RTL.
///
/// `Icon` mirrors an [IconData] with `matchTextDirection` when the ambient
/// direction is RTL. The glyph of `chevron_left` / `arrow_back*` points left,
/// the glyph of `chevron_right` / `arrow_forward*` points right. So under RTL
/// every one of them is drawn pointing the other way.
void main() {
  /// The glyph's own direction in the font: -1 left, +1 right.
  const glyph = <String, ({IconData icon, int points})>{
    'chevron_left': (icon: Icons.chevron_left, points: -1),
    'chevron_right': (icon: Icons.chevron_right, points: 1),
    'chevron_left_rounded': (icon: Icons.chevron_left_rounded, points: -1),
    'chevron_right_rounded': (icon: Icons.chevron_right_rounded, points: 1),
    'arrow_back': (icon: Icons.arrow_back, points: -1),
    'arrow_back_rounded': (icon: Icons.arrow_back_rounded, points: -1),
    'arrow_forward_rounded': (icon: Icons.arrow_forward_rounded, points: 1),
    'arrow_back_ios_new_rounded': (
      icon: Icons.arrow_back_ios_new_rounded,
      points: -1,
    ),
  };

  /// What the screen shows: the glyph direction times the mirror `Icon`
  /// applies (read from the real widget tree, not assumed).
  Future<int> drawnDirection(
    WidgetTester tester,
    IconData icon,
    TextDirection direction,
    int glyphPoints,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: direction,
        child: Center(child: Icon(icon, key: const Key('icon'))),
      ),
    );
    final transforms = tester.widgetList<Transform>(
      find.descendant(
        of: find.byKey(const Key('icon')),
        matching: find.byType(Transform),
      ),
    );
    final mirrored = transforms.any(
      (t) =>
          t.transform.getColumn(0).x == -1.0 &&
          t.transform.getColumn(1).y == 1.0,
    );
    return mirrored ? -glyphPoints : glyphPoints;
  }

  group('under RTL', () {
    for (final entry in glyph.entries) {
      testWidgets('${entry.key} is flagged matchTextDirection and mirrored', (
        tester,
      ) async {
        expect(entry.value.icon.matchTextDirection, isTrue);

        final shown = await drawnDirection(
          tester,
          entry.value.icon,
          TextDirection.rtl,
          entry.value.points,
        );
        expect(shown, -entry.value.points);
      });
    }

    testWidgets('chevron_left, used as "go forward", points right: wrong', (
      tester,
    ) async {
      final shown = await drawnDirection(
        tester,
        Icons.chevron_left,
        TextDirection.rtl,
        -1,
      );
      expect(shown, 1, reason: 'drawn pointing right');
      // "Forward" in RTL is to the left.
      expect(shown, isNot(-1));
    });

    testWidgets('chevron_right, the icon that does go forward in RTL, points '
        'left', (tester) async {
      final shown = await drawnDirection(
        tester,
        Icons.chevron_right,
        TextDirection.rtl,
        1,
      );
      expect(shown, -1);
    });

    testWidgets('arrow_forward_rounded as a back button points left: wrong', (
      tester,
    ) async {
      final shown = await drawnDirection(
        tester,
        Icons.arrow_forward_rounded,
        TextDirection.rtl,
        1,
      );
      expect(shown, -1, reason: 'drawn pointing left');
      // "Back" in RTL is to the right.
      expect(shown, isNot(1));
    });

    testWidgets('arrow_back_rounded, the icon that does go back in RTL, '
        'points right', (tester) async {
      final shown = await drawnDirection(
        tester,
        Icons.arrow_back_rounded,
        TextDirection.rtl,
        -1,
      );
      expect(shown, 1);
    });
  });

  group('under LTR nothing is mirrored', () {
    testWidgets('chevron_left points left', (tester) async {
      expect(
        await drawnDirection(tester, Icons.chevron_left, TextDirection.ltr, -1),
        -1,
      );
    });
  });

  /// The direction an [Icon] found by [finder] is drawn: its glyph direction
  /// times the mirror applied by the `Icon` widget.
  int drawn(WidgetTester tester, Finder finder, int glyphPoints) {
    final mirrored = tester
        .widgetList<Transform>(
          find.descendant(of: finder, matching: find.byType(Transform)),
        )
        .any((t) => t.transform.getColumn(0).x == -1.0);
    return mirrored ? -glyphPoints : glyphPoints;
  }

  group('the widgets in core point the right way under RTL', () {
    testWidgets('week selector: previous faces the start (right), next the '
        'end (left)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: OrderWeekSelector(offset: 1, onChanged: (_) {}),
            ),
          ),
        ),
      );
      final previous = find.descendant(
        of: find.byTooltip('الأسبوع السابق'),
        matching: find.byType(Icon),
      );
      final next = find.descendant(
        of: find.byTooltip('الأسبوع التالي'),
        matching: find.byType(Icon),
      );

      // Previous sits at the right (the start); next at the left.
      expect(
        tester.getCenter(previous).dx,
        greaterThan(tester.getCenter(next).dx),
      );
      expect(drawn(tester, previous, -1), 1, reason: 'previous points right');
      expect(drawn(tester, next, 1), -1, reason: 'next points left');
    });

    testWidgets('the gold bar of a green panel points left, to "forward"', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: JovxBrandGoldBar(
                icon: Icons.stars,
                label: 'نقاطي',
                value: '10',
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      final chevron = find.byIcon(Icons.chevron_right);
      expect(chevron, findsOneWidget);
      expect(drawn(tester, chevron.first, 1), -1);
    });
  });
}
