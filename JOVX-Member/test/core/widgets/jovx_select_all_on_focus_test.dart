import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_select_all_on_focus.dart';

void main() {
  late TextEditingController price, points, note;

  Future<void> open(WidgetTester tester) async {
    price = TextEditingController(text: '54000');
    points = TextEditingController(text: '1200');
    note = TextEditingController(text: 'سطر أول\nسطر ثان');
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => JovxSelectAllOnFocus(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              TextField(key: const Key('price'), controller: price),
              TextField(key: const Key('points'), controller: points),
              TextField(key: const Key('note'), controller: note, maxLines: 3),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> press(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
  }

  testWidgets('the first press selects everything, the second places the cursor', (tester) async {
    await open(tester);
    await press(tester, 'price');
    expect(price.selection.textInside(price.text), '54000');
    await press(tester, 'price');
    expect(price.selection.isCollapsed, isTrue);

    await press(tester, 'points');
    expect(points.selection.textInside(points.text), '1200');
    await press(tester, 'price');
    expect(price.selection.textInside(price.text), '54000', reason: 'coming back is a first press again');
  });

  testWidgets('a text of several lines keeps its cursor', (tester) async {
    await open(tester);
    await press(tester, 'note');
    expect(note.selection.isCollapsed, isTrue);
  });
}
