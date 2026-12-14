import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/widgets/admin_pager.dart';

import 'admin_widgets_harness.dart';

void main() {
  Finder button(String tooltip) => find.ancestor(
    of: find.byTooltip(tooltip),
    matching: find.byType(IconButton),
  );

  bool enabled(WidgetTester tester, String tooltip) =>
      tester.widget<IconButton>(button(tooltip)).onPressed != null;

  Future<void> pump(
    WidgetTester tester, {
    required int page,
    required bool hasNext,
    bool busy = false,
    VoidCallback? onPrevious,
    VoidCallback? onNext,
    TextDirection direction = TextDirection.rtl,
  }) => pumpAdmin(
    tester,
    Scaffold(
      body: AdminPager(
        page: page,
        hasNext: hasNext,
        busy: busy,
        onPrevious: onPrevious ?? () {},
        onNext: onNext ?? () {},
      ),
    ),
    direction: direction,
  );

  testWidgets('first page: previous disabled, next enabled', (tester) async {
    await pump(tester, page: 1, hasNext: true);
    expect(find.text('صفحة 1'), findsOneWidget);
    expect(enabled(tester, 'الصفحة السابقة'), isFalse);
    expect(enabled(tester, 'الصفحة التالية'), isTrue);
  });

  testWidgets('last page: next disabled, previous enabled', (tester) async {
    await pump(tester, page: 3, hasNext: false);
    expect(find.text('صفحة 3'), findsOneWidget);
    expect(enabled(tester, 'الصفحة السابقة'), isTrue);
    expect(enabled(tester, 'الصفحة التالية'), isFalse);
  });

  testWidgets('taps call the right callback', (tester) async {
    final calls = <String>[];
    await pump(
      tester,
      page: 2,
      hasNext: true,
      onPrevious: () => calls.add('prev'),
      onNext: () => calls.add('next'),
    );
    await tester.tap(button('الصفحة التالية'));
    await tester.tap(button('الصفحة السابقة'));
    expect(calls, ['next', 'prev']);
  });

  testWidgets('busy disables both directions', (tester) async {
    await pump(tester, page: 2, hasNext: true, busy: true);
    expect(enabled(tester, 'الصفحة السابقة'), isFalse);
    expect(enabled(tester, 'الصفحة التالية'), isFalse);
  });

  testWidgets('a single page renders nothing', (tester) async {
    await pump(tester, page: 1, hasNext: false);
    expect(find.byType(IconButton), findsNothing);
    expect(find.textContaining('صفحة'), findsNothing);
  });

  testWidgets('RTL: previous sits on the right, pointing right', (
    tester,
  ) async {
    await pump(tester, page: 2, hasNext: true);
    final previous = tester.getCenter(button('الصفحة السابقة'));
    final next = tester.getCenter(button('الصفحة التالية'));
    expect(previous.dx, greaterThan(next.dx));
    expect(
      find.descendant(
        of: button('الصفحة السابقة'),
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsOneWidget,
    );
  });

  testWidgets('LTR mirrors it', (tester) async {
    await pump(tester, page: 2, hasNext: true, direction: TextDirection.ltr);
    final previous = tester.getCenter(button('الصفحة السابقة'));
    final next = tester.getCenter(button('الصفحة التالية'));
    expect(previous.dx, lessThan(next.dx));
    expect(
      find.descendant(
        of: button('الصفحة السابقة'),
        matching: find.byIcon(Icons.chevron_left),
      ),
      findsOneWidget,
    );
  });

  testWidgets('buttons are at least 48 by 48', (tester) async {
    await pump(tester, page: 2, hasNext: true);
    for (final tooltip in ['الصفحة السابقة', 'الصفحة التالية']) {
      final size = tester.getSize(button(tooltip));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });
}
