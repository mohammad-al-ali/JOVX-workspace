import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_search_row.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget row) => tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: row)),
      ),
    ),
  );

  testWidgets('the search row shows its hint and one square button per action', (tester) async {
    final taps = <String>[];
    await pump(
      tester,
      JovxSearchRow(
        controller: TextEditingController(),
        hintText: 'ابحث',
        clearTooltip: 'مسح',
        onChanged: (_) {},
        fieldKey: const Key('field'),
        actions: [
          JovxSearchAction(
            key: const Key('favorites'),
            icon: Icons.favorite_border_rounded,
            tooltip: 'المفضلة',
            onTap: () => taps.add('favorites'),
          ),
          JovxSearchAction(
            key: const Key('filter'),
            icon: Icons.tune_rounded,
            tooltip: 'فلترة',
            onTap: () => taps.add('filter'),
            count: 2,
          ),
        ],
      ),
    );

    expect(find.text('ابحث'), findsOneWidget);
    expect(find.text('2'), findsOneWidget, reason: 'the count of filters in use');
    expect(tester.getSize(find.byKey(const Key('filter'))), const Size.square(JovxSearchRow.buttonSize));
    expect(
      tester.getSize(find.byKey(const Key('favorites'))),
      tester.getSize(find.byKey(const Key('filter'))),
      reason: 'every button is the same square',
    );
    await tester.tap(find.byKey(const Key('favorites')));
    await tester.tap(find.byKey(const Key('filter')));
    expect(taps, ['favorites', 'filter']);
  });

  testWidgets('typing tells the page and the clear button empties the box', (tester) async {
    final controller = TextEditingController();
    final changes = <String>[];
    var submitted = 0;
    Widget row() => StatefulBuilder(
      builder: (context, setState) => JovxSearchRow(
        controller: controller,
        hintText: 'ابحث',
        clearTooltip: 'مسح',
        onChanged: (value) => setState(() => changes.add(value)),
        onSubmitted: () => submitted++,
        fieldKey: const Key('field'),
      ),
    );
    await pump(tester, row());
    expect(find.byTooltip('مسح'), findsNothing, reason: 'nothing to clear yet');

    await tester.enterText(find.byKey(const Key('field')), 'قهوة');
    await tester.pump();
    expect(changes, ['قهوة']);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(submitted, 1);

    await tester.tap(find.byTooltip('مسح'));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(changes, ['قهوة', '']);
    expect(find.byTooltip('مسح'), findsNothing);
  });
}
