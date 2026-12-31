import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/widgets/admin_snack.dart';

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

  Rect card(WidgetTester tester, String text) =>
      tester.getRect(find.ancestor(of: find.text(text), matching: find.byType(Material)).first);

  testWidgets('the newest message takes the top and earlier ones move down, narrower', (tester) async {
    await show(tester);
    showAdminSnack(context, 'first');
    await wait(tester, 400);
    final alone = card(tester, 'first');
    expect(alone.top, lessThan(100), reason: 'messages appear at the top');

    showAdminSnack(context, 'second');
    await wait(tester, 400);
    showAdminSnack(context, 'third');
    await wait(tester, 400);

    final third = card(tester, 'third');
    final second = card(tester, 'second');
    final first = card(tester, 'first');
    expect(third.top, closeTo(alone.top, 1));
    expect(third.width, closeTo(alone.width, 1));
    expect(second.top, greaterThan(third.bottom - 1));
    expect(first.top, greaterThan(second.bottom - 1));
    expect(second.width, lessThan(third.width));
    expect(first.width, lessThan(second.width));
    await wait(tester, 4000);
  });

  testWidgets('each message leaves three seconds after it appeared', (tester) async {
    await show(tester);
    showAdminSnack(context, 'first');
    await wait(tester, 1500);
    showAdminSnack(context, 'second');
    await wait(tester, 1200);
    expect(find.text('first'), findsOneWidget);

    await wait(tester, 900);
    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);

    await wait(tester, 1500);
    expect(find.text('second'), findsNothing);
  });

  testWidgets('a message can be swiped away', (tester) async {
    await show(tester);
    showAdminSnack(context, 'swipe me');
    await wait(tester, 500);

    await tester.fling(find.text('swipe me'), const Offset(500, 0), 1500);
    await wait(tester, 600);

    expect(find.text('swipe me'), findsNothing);
  });

  testWidgets('the same message again is shown once', (tester) async {
    await show(tester);
    showAdminSnack(context, 'again');
    showAdminSnack(context, 'again');
    await wait(tester, 400);

    expect(find.text('again'), findsOneWidget);
    await wait(tester, 3600);
    expect(find.text('again'), findsNothing);
  });

  testWidgets('every message stays on screen until its own time ends', (tester) async {
    await show(tester);
    for (final text in ['one', 'two', 'three', 'four', 'five', 'six']) {
      showAdminSnack(context, text);
    }
    await wait(tester, 400);

    expect(find.text('one'), findsOneWidget);
    expect(find.text('six'), findsOneWidget);
    // The width stops shrinking so that older messages stay readable.
    expect(card(tester, 'one').width, closeTo(card(tester, 'two').width, 1));
    await wait(tester, 4000);
    expect(find.text('one'), findsNothing);
  });

  testWidgets('a message with a button stays six seconds', (tester) async {
    await show(tester);
    showAdminSnack(context, 'retry?', action: SnackBarAction(label: 'go', onPressed: () {}));
    await wait(tester, 5600);
    expect(find.text('retry?'), findsOneWidget);

    await wait(tester, 1000);
    expect(find.text('retry?'), findsNothing);
  });

  testWidgets('the button runs its action and closes the message', (tester) async {
    var pressed = 0;
    await show(tester);
    showAdminSnack(context, 'retry?', action: SnackBarAction(label: 'go', onPressed: () => pressed++));
    await wait(tester, 400);

    await tester.tap(find.text('go'));
    await wait(tester, 100);

    expect(pressed, 1);
    expect(find.text('retry?'), findsNothing);
  });
}
