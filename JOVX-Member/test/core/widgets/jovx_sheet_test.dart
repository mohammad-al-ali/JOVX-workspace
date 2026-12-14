import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_sheet.dart';

void main() {
  const contentKey = Key('sheet-content');

  Future<void> openSheet(
    WidgetTester tester, {
    required ValueChanged<String?> onClosed,
    Widget? content,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async => onClosed(
                    await showJovxSheet<String>(
                      context: context,
                      builder: (sheet) =>
                          content ??
                          SizedBox(
                            key: contentKey,
                            height: 100,
                            child: TextButton(
                              onPressed: () => Navigator.pop(sheet, 'chosen'),
                              child: const Text('اختيار'),
                            ),
                          ),
                    ),
                  ),
                  child: const Text('فتح'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('فتح'));
    await tester.pumpAndSettle();
  }

  testWidgets('the sheet has a drag handle and scroll control', (tester) async {
    await openSheet(tester, onClosed: (_) {});

    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.showDragHandle, isTrue);
    // Full-height control: the route may use the whole screen.
    final route = ModalRoute.of(tester.element(find.byKey(contentKey)))!;
    expect(route, isA<ModalBottomSheetRoute<String>>());
    expect((route as ModalBottomSheetRoute<String>).isScrollControlled, isTrue);
  });

  testWidgets('what the content pops is what the caller gets', (tester) async {
    String? result = 'unset';
    await openSheet(tester, onClosed: (value) => result = value);

    await tester.tap(find.text('اختيار'));
    await tester.pumpAndSettle();

    expect(result, 'chosen');
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('dismissing the sheet returns null', (tester) async {
    String? result = 'unset';
    await openSheet(tester, onClosed: (value) => result = value);

    await tester.tapAt(const Offset(10, 10)); // the barrier above the sheet
    await tester.pumpAndSettle();

    expect(result, isNull);
  });

  testWidgets('the content stays above the system bar', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);

    await openSheet(tester, onClosed: (_) {});

    expect(tester.getBottomLeft(find.byKey(contentKey)).dy, 600 - 34);
  });

  testWidgets('the content is lifted above the keyboard once', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    // As on a phone: with the keyboard up, the system bar is under it, so
    // `padding` is 0 while `viewPadding` keeps the bar.
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    addTearDown(tester.view.reset);

    await openSheet(tester, onClosed: (_) {});

    expect(tester.getBottomLeft(find.byKey(contentKey)).dy, 600 - 250);
  });

  testWidgets('a child that reads the keyboard inset sees none: it is '
      'handled above it', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    addTearDown(tester.view.reset);

    double? seen;
    await openSheet(
      tester,
      onClosed: (_) {},
      content: Builder(
        builder: (context) {
          seen = MediaQuery.viewInsetsOf(context).bottom;
          return const SizedBox(key: contentKey, height: 50);
        },
      ),
    );

    expect(seen, 0);
  });

  testWidgets('a background colour is passed to the sheet', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showJovxSheet<void>(
              context: context,
              backgroundColor: Colors.amber,
              builder: (_) => const SizedBox(height: 50),
            ),
            child: const Text('فتح'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('فتح'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<BottomSheet>(find.byType(BottomSheet)).backgroundColor,
      Colors.amber,
    );
  });

  testWidgets('a tall sheet stops below the status bar and keeps the bottom '
      'inset once', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 30);
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 30);
    addTearDown(tester.view.reset);

    await openSheet(
      tester,
      onClosed: (_) {},
      content: const SingleChildScrollView(
        child: SizedBox(key: contentKey, height: 2000),
      ),
    );

    final sheetRect = tester.getRect(find.byType(BottomSheet));
    expect(sheetRect.top, greaterThanOrEqualTo(40));
    // The viewport inside it ends 30 px above the screen bottom, once.
    expect(tester.getRect(find.byType(SingleChildScrollView)).bottom, 600 - 30);
  });
}
