import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/widgets/admin_load_problem.dart';
import 'package:jovx_admin_flutter/widgets/admin_section_chips.dart';

void main() {
  Widget app(Widget child) => MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(body: child),
    ),
  );

  testWidgets('a failure shows its reason and tries again', (tester) async {
    var tries = 0;
    await tester.pumpWidget(
      app(AdminLoadProblem(message: 'انقطع الاتصال', onRetry: () => tries++)),
    );
    expect(find.text('انقطع الاتصال'), findsOneWidget);
    await tester.tap(find.text(AdminLoadProblemStrings.retry));
    expect(tries, 1);
  });

  testWidgets('a screen that has not moved yet asks for no retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        AdminLoadProblem(
          message: adminErrorText(const AdminApiException('AUTH_REQUIRED')),
          onRetry: () {},
        ),
      ),
    );
    expect(find.text(AdminLoadProblemStrings.preparingTitle), findsOneWidget);
    expect(find.text(AdminLoadProblemStrings.retry), findsNothing);
  });

  test('only the not-moved error replaces the text of the screen', () {
    expect(
      adminLoadFailure(const AdminApiException('AUTH_REQUIRED'), 'x'),
      adminScreenNotMovedText,
    );
    expect(adminLoadFailure(const AdminApiException('NETWORK_ERROR'), 'x'), 'x');
    expect(adminLoadFailure(StateError('y'), 'x'), 'x');
  });

  testWidgets('the chosen section is scrolled into view', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget chips(int selected) => app(
      AdminSectionChips<int>(
        sections: {for (var i = 0; i < 8; i++) i: 'قسم طويل $i'},
        selected: selected,
        onSelected: (_) {},
      ),
    );
    await tester.pumpWidget(chips(0));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('قسم طويل 7')).right, lessThan(0));
    await tester.pumpWidget(chips(7));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('قسم طويل 7')).left, greaterThanOrEqualTo(0));
  });
}
