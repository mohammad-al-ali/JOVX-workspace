import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/state/coalesced_refresh.dart';
import 'package:jovx_admin_flutter/widgets/admin_catalog_browser.dart';

void main() {
  test('refresh burst performs one initial and one follow-up read', () async {
    final queue = CoalescedRefresh();
    final gate = Completer<void>();
    var calls = 0;
    Future<void> read() async { calls++; if (calls == 1) await gate.future; }
    final tasks = [queue.run(read)];
    for (var i = 0; i < 30; i++) { tasks.add(queue.run(read)); }
    expect(calls, 1);
    gate.complete();
    await Future.wait(tasks);
    expect(calls, 2);
    await queue.run(read);
    expect(calls, 3);
  });
  test('failed refresh does not lock future refreshes', () async {
    final queue = CoalescedRefresh();
    await expectLater(queue.run(() async { throw StateError('offline'); }), throwsStateError);
    var completed = false;
    await queue.run(() async { completed = true; });
    expect(completed, isTrue);
  });
  testWidgets('large catalog builds visible rows and still searches every row', (t) async {
    var built = 0;
    final rows = List.generate(1000, (i) => <String, dynamic>{'id': '$i', 'name': 'product-$i'});
    await t.pumpWidget(MaterialApp(home: Scaffold(body: AdminCatalogBrowser(
      rows: rows, searchText: (r) => '${r['name']}', statusLabels: const {},
      itemBuilder: (r) { built++; return SizedBox(height: 80, child: Text('${r['name']}')); },
      onRefresh: () async {}, emptyMessage: 'empty',
    ))));
    await t.pumpAndSettle();
    expect(built, lessThan(50));
    expect(find.text('product-999'), findsNothing);
    await t.enterText(find.byType(TextField), 'product-999');
    await t.pumpAndSettle();
    // The row itself: the search field holds the same text.
    expect(find.byWidgetPredicate((w) => w is Text && w.data == 'product-999'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
