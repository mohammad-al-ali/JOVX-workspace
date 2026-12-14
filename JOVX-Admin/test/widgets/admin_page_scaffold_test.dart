import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/widgets/admin_page_scaffold.dart';

import 'admin_widgets_harness.dart';

void main() {
  testWidgets('shows title, actions, body and bottom in RTL', (tester) async {
    await pumpAdmin(
      tester,
      AdminPageScaffold(
        title: 'العنوان',
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.add))],
        body: const Text('المحتوى'),
        bottom: const Text('الأسفل'),
      ),
    );
    expect(
      Directionality.of(tester.element(find.byType(AdminPageScaffold))),
      TextDirection.rtl,
    );
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('العنوان')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.text('المحتوى'), findsOneWidget);
    expect(find.text('الأسفل'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('الأسفل')).dy,
      greaterThan(tester.getTopLeft(find.text('المحتوى')).dy),
    );
  });

  testWidgets('without onRefresh there is no refresh indicator', (
    tester,
  ) async {
    await pumpAdmin(
      tester,
      const AdminPageScaffold(title: 't', body: Text('b')),
    );
    expect(find.byType(RefreshIndicator), findsNothing);
  });

  testWidgets('pulling the body calls onRefresh', (tester) async {
    var refreshes = 0;
    await pumpAdmin(
      tester,
      AdminPageScaffold(
        title: 't',
        onRefresh: () async => refreshes++,
        body: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [Text('row')],
        ),
      ),
    );
    await tester.fling(find.text('row'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });
}
