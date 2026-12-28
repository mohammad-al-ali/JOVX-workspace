import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/shell/admin_bottom_bar.dart';
import 'package:jovx_admin_flutter/features/shell/admin_quick_actions.dart';
import 'package:jovx_admin_flutter/features/shell/admin_shell_strings.dart';

/// Pumps the bar with these actions and returns the ids of the ones that ran.
Future<List<String>> pumpBar(WidgetTester tester, List<String> ids) async {
  final ran = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          bottomNavigationBar: AdminBottomBar(
            selectedIndex: 0,
            onSelected: (_) {},
            tabs: const [
              AdminBarTab(
                label: 'الرئيسية',
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
              ),
              AdminBarTab(
                label: 'الأعضاء',
                icon: Icons.people_outline_rounded,
                selectedIcon: Icons.people_rounded,
              ),
            ],
            actions: [
              for (final id in ids)
                AdminQuickAction(
                  id: id,
                  label: 'action $id',
                  icon: Icons.add,
                  run: () => ran.add(id),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  return ran;
}

/// Presses «+» and keeps the finger down until the menu is open.
Future<TestGesture> hold(WidgetTester tester) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.byKey(const Key('nav-add-button'))),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
  return gesture;
}

Finder item(String id) => find.byKey(Key('quick-action-$id'));

void main() {
  const all = ['sale', 'partner', 'topup', 'card', 'message'];

  testWidgets('a tap on «+» starts a sale without opening the menu', (
    tester,
  ) async {
    final ran = await pumpBar(tester, all);
    await tester.tap(find.byKey(const Key('nav-add-button')));
    await tester.pumpAndSettle();
    expect(ran, ['sale']);
    expect(item('partner'), findsNothing);
  });

  testWidgets('holding «+» offers everything except the sale', (tester) async {
    final ran = await pumpBar(tester, all);
    final gesture = await hold(tester);
    expect(item('sale'), findsNothing);
    for (final id in all.skip(1)) {
      expect(item(id), findsOneWidget);
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(ran, isEmpty);
  });

  testWidgets('sliding to an action and letting go runs it', (tester) async {
    final ran = await pumpBar(tester, all);
    final gesture = await hold(tester);
    await gesture.moveTo(tester.getCenter(item('topup')));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(ran, ['topup']);
    expect(item('topup'), findsNothing);
  });

  testWidgets('letting go away from the icons does nothing', (tester) async {
    final ran = await pumpBar(tester, all);
    final gesture = await hold(tester);
    await gesture.moveTo(tester.getCenter(item('topup')));
    await tester.pump();
    await gesture.moveTo(const Offset(20, 20));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(ran, isEmpty);
    expect(item('topup'), findsNothing);
  });

  testWidgets('without the sale, a tap says to hold', (tester) async {
    final ran = await pumpBar(tester, ['message']);
    await tester.tap(find.byKey(const Key('nav-add-button')));
    await tester.pumpAndSettle();
    expect(ran, isEmpty);
    expect(find.text(AdminShellStrings.holdToAdd), findsOneWidget);
    expect(item('message'), findsNothing);
  });

  testWidgets('an account that can create nothing has no «+»', (tester) async {
    await pumpBar(tester, const []);
    expect(find.byKey(const Key('nav-add-button')), findsNothing);
    expect(find.text('الأعضاء'), findsOneWidget);
  });
}
