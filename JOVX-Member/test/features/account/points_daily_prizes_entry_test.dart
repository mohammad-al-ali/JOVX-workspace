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

  testWidgets('points and rewards opened from the account offers the daily prizes', (tester) async {
    await open(tester, historyOnly: true);

    expect(find.byKey(const Key('points-daily-prizes')), findsOneWidget);
    expect(find.text('جوائزي اليومية'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the points store history is unchanged', (tester) async {
    await open(tester, historyOnly: false);

    expect(find.byKey(const Key('points-daily-prizes')), findsNothing);
  });
}
