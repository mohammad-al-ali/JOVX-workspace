import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/points/domain/points_models.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';
import 'points_visual_v01763_test.dart' as visual;

Map<String, dynamic> pageData() {
  final data = visual.fixture();
  data['rows'] = List.generate(6, (i) => {
    'id': 'initial-$i', 'direction': 'credit', 'points': 1,
    'source_type': 'STORE_PURCHASE', 'partner_name': 'متجر $i',
  });
  data['summary'] = {'earned_total': 151, 'spent_total': 0, 'entries': 151};
  data['has_more'] = true;
  data['next_cursor'] = {'created_at': '2026-09-15', 'id': 'cursor'};
  return data;
}
class PagingRepository extends visual.FakePointsRepository {
  final requests = <String>[];
  final cursors = <Map<String, dynamic>?>[];
  Completer<PointsSnapshot>? historyPending;
  bool fail = false;
  PagingRepository() : super(pageData());
  @override
  Future<PointsSnapshot> loadHistory({String filter = 'all', Map<String, dynamic>? cursor}) async {
    requests.add(filter); cursors.add(cursor);
    if (fail) throw StateError('offline');
    if (historyPending != null) return historyPending!.future;
    final data = visual.fixture();
    data['rows'] = [{
      'id': 'last', 'direction': 'credit', 'points': 200,
      'source_type': 'STORE_REDEEM_REFUND', 'partner_name': 'آخر حركة',
    }];
    return PointsSnapshot.fromJson(data);
  }
}
/// Picks a source in the sheet behind the filter button. The answer of the
/// choice may still be on its way when this returns.
Future<void> _choose(WidgetTester tester, String value) async {
  await tester.tap(find.byKey(const Key('points-filter')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('points-filter-$value')));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  Future<void> open(WidgetTester tester, PagingRepository repository) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: PointsScreen(repository: repository)));
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('points-history-action'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }
  testWidgets('history retries failed page, appends its refund, and uses the server total', (tester) async {
    final repository = PagingRepository();
    await open(tester, repository);
    repository.fail = true;
    await tester.tap(find.text('تحميل المزيد')); await tester.pumpAndSettle();
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    repository.fail = false;
    await tester.tap(find.text('إعادة المحاولة')); await tester.pumpAndSettle();
    expect(repository.cursors.first?['id'], 'cursor');
    expect(find.text('تحميل المزيد'), findsNothing);
    await tester.scrollUntilVisible(find.text('إعادة نقاط مكافأة ملغاة'), 200,
        scrollable: find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first);
    expect(find.text('إعادة نقاط مكافأة ملغاة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('changing filters ignores late page responses and closed sheet responses', (tester) async {
    final repository = PagingRepository(); await open(tester, repository);
    final pending = Completer<PointsSnapshot>(); repository.historyPending = pending;
    await _choose(tester, 'store');
    repository.historyPending = null;
    await _choose(tester, 'rewards'); await tester.pumpAndSettle();
    pending.complete(PointsSnapshot.fromJson(pageData())); await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(repository.requests, ['store', 'rewards']);
    expect(find.descendant(of: sheet, matching: find.text('آخر حركة')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('متجر 0')), findsNothing);
    final closePending = Completer<PointsSnapshot>(); repository.historyPending = closePending;
    await _choose(tester, 'partners');
    await tester.tap(find.byTooltip('إغلاق')); await tester.pumpAndSettle();
    closePending.complete(PointsSnapshot.fromJson(pageData())); await tester.pumpAndSettle();
    expect(repository.requests, ['store', 'rewards', 'partners']);
    expect(sheet, findsNothing);
    expect(tester.takeException(), isNull);
  });
}

