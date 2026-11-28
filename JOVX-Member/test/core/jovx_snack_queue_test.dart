import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_snack.dart';

void main() {
  late BuildContext context;

  Future<void> show(WidgetTester tester) => tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(builder: (c) {
            context = c;
            return const SizedBox.expand();
          }),
        ),
      ));

  Future<void> wait(WidgetTester tester, int milliseconds) async {
    for (var passed = 0; passed < milliseconds; passed += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('messages appear one after another and leave on their own', (tester) async {
    await show(tester);
    showJovxSnack(context, 'first');
    showJovxSnack(context, 'second');
    await wait(tester, 500);
    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsNothing);

    // The waiting message takes over once the first has been readable.
    await wait(tester, 2000);
    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);

    await wait(tester, 4500);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a message with a button also leaves on its own', (tester) async {
    await show(tester);
    showJovxSnack(context, 'retry?', action: SnackBarAction(label: 'go', onPressed: () {}));
    await wait(tester, 1000);
    expect(find.text('go'), findsOneWidget);

    await wait(tester, 7000);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a message can be swiped away', (tester) async {
    await show(tester);
    showJovxSnack(context, 'swipe me');
    await wait(tester, 800);

    await tester.fling(find.text('swipe me'), const Offset(500, 0), 1500);
    await wait(tester, 800);

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('the same message twice in a row is shown once', (tester) async {
    await show(tester);
    showJovxSnack(context, 'again');
    showJovxSnack(context, 'again');
    await wait(tester, 4500);

    expect(find.byType(SnackBar), findsNothing);
  });
}
