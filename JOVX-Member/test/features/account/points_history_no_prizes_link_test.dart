import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';

import '../../points_history_paging_v01764_test.dart' show PagingRepository;

void main() {
  Future<void> open(WidgetTester tester, {required bool historyOnly}) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: PointsScreen(repository: PagingRepository(), historyOnly: historyOnly),
    ));
    await tester.pumpAndSettle();
    if (!historyOnly) {
      await tester.tap(find.byKey(const Key('points-history-action')));
      await tester.pumpAndSettle();
    }
  }

  // The daily prizes page was removed until it is rebuilt on Spring (owner,
  // 2026-12-14): the history no longer links to it from either entry.
  for (final historyOnly in [true, false]) {
    testWidgets('the points history has no daily prizes link (historyOnly: $historyOnly)', (tester) async {
      await open(tester, historyOnly: historyOnly);

      expect(find.byKey(const Key('points-daily-prizes')), findsNothing);
      expect(find.text('جوائزي اليومية'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
