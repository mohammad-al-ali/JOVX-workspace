import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/core/utils/admin_utils.dart';
import 'package:jovx_admin_flutter/core/utils/admin_week.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/transactions/transactions_screen.dart';
import 'package:jovx_admin_flutter/widgets/admin_weekly_records.dart';

class _Transactions extends Fake implements AdminRepository {
  @override
  Future<Map<String, dynamic>> transactions() async => {
    'rows': [
      {
        'id': 'new',
        'member_name': 'عضو جديد',
        'partner_name': 'متجر',
        'confirmed_at': '2026-10-02T21:00:00Z',
        'status': 'confirmed',
      },
      {
        'id': 'old',
        'member_name': 'عضو قديم',
        'partner_name': 'متجر',
        'confirmed_at': '2026-10-02T20:59:59Z',
        'status': 'confirmed',
      },
    ],
  };
}

Widget _host(Widget child) => MaterialApp(
  theme: buildAdminTheme(),
  home: Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(body: child),
  ),
);

void main() {
  test(
    'Friday final microsecond and Saturday midnight belong to different weeks',
    () {
      final groups = groupAdminWeeks([
        {'created_at': '2026-10-02T20:59:59.999999Z'},
        {'created_at': '2026-10-02T21:00:00Z'},
        {'created_at': '2026-10-09T20:59:59.999999Z'},
        {'created_at': '2026-10-09T21:00:00Z'},
      ]);
      expect(groups.map((g) => g.id), [
        '2026-10-10',
        '2026-10-03',
        '2026-09-26',
      ]);
      expect(groups.map((g) => g.indices), [
        [3],
        [2, 1],
        [0],
      ]);
      expect(
        AdminWeek.range(groups[1].start!),
        'السبت 2026-10-03 — الجمعة 2026-10-09',
      );
    },
  );
  test(
    'all seven days map to Saturday across year and leap-day boundaries',
    () {
      for (final start in [
        DateTime.utc(2026, 12, 26),
        DateTime.utc(2024, 2, 24),
      ]) {
        for (var day = 0; day < 7; day++) {
          expect(AdminWeek.start(start.add(Duration(days: day))), start);
        }
        expect(
          AdminWeek.start(start.add(const Duration(days: 7))),
          start.add(const Duration(days: 7)),
        );
      }
    },
  );
  test('explicit offsets, UTC and date-only values use one reporting zone', () {
    for (final value in [
      '2026-10-03T00:00:00+03:00',
      '2026-10-02T21:00:00Z',
      '2026-10-02T21:00:00',
    ]) {
      expect(AdminWeek.localDateTime(value), DateTime.utc(2026, 10, 3));
      expect(dateTimeText(value), '03/10/2026 00:00');
    }
    expect(AdminWeek.localDateTime('2026-10-02'), DateTime.utc(2026, 10, 2));
    expect(
      AdminWeek.current(DateTime.utc(2026, 10, 2, 21)),
      DateTime.utc(2026, 10, 3),
    );
  });
  test(
    'invalid preferred timestamp falls back; undated records are never dropped',
    () {
      final groups = groupAdminWeeks(
        [
          {'confirmed_at': 'bad', 'created_at': '2026-10-03T04:00:00Z'},
          {'confirmed_at': null},
          {'confirmed_at': ''},
        ],
        dateFields: ['confirmed_at', 'created_at'],
      );
      expect(groups.map((g) => g.id), ['2026-10-03', 'undated']);
      expect(groups.last.indices, [1, 2]);
      expect(groupAdminWeeks([]), isEmpty);
    },
  );
  test(
    'pagination-sized input preserves all rows and stable order without mutation',
    () {
      final rows = List.generate(
        250,
        (i) => <String, dynamic>{
          'id': i,
          'created_at': DateTime.utc(
            2026,
            10,
            4,
          ).subtract(Duration(hours: i)).toIso8601String(),
        },
      );
      final indices = groupAdminWeeks(rows).expand((g) => g.indices).toList();
      expect(indices.length, 250);
      expect(indices.toSet().length, 250);
      expect(rows.first['id'], 0);
      expect(rows.last['id'], 249);
      expect(
        groupAdminWeeks([
          {'created_at': '2026-10-03'},
          {'created_at': '2026-10-03'},
        ]).single.indices,
        [0, 1],
      );
    },
  );
  testWidgets('old history expands and preserves actions on narrow RTL', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SingleChildScrollView(
          child: AdminWeeklyRecords(
            rows: const [
              {'id': 'recent', 'created_at': '2026-10-03'},
              {'id': 'older', 'created_at': '2026-09-26'},
            ],
            storageKey: 'history',
            recordBuilder: (row) => TextButton(
              onPressed: () => taps++,
              child: Text('${row['id']}'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('recent'), findsOneWidget);
    expect(find.text('older'), findsNothing);
    await tester.tap(find.textContaining('الجمعة 2026-10-02'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('older'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('refresh reveals old actionable rows automatically', (
    tester,
  ) async {
    Future<void> render(bool pending) => tester.pumpWidget(
      _host(
        SingleChildScrollView(
          child: AdminWeeklyRecords(
            rows: [
              {'id': 'recent', 'created_at': '2026-10-03'},
              {
                'id': 'old pending',
                'created_at': '2026-09-26',
                'pending': pending,
              },
            ],
            storageKey: 'requests',
            needsAction: (row) => row['pending'] == true,
            recordBuilder: (row) => Text('${row['id']}'),
          ),
        ),
      ),
    );
    await render(false);
    expect(find.text('old pending'), findsNothing);
    await render(true);
    expect(find.text('old pending'), findsOneWidget);
    expect(find.textContaining('يحتاج متابعة'), findsOneWidget);
  });
  testWidgets('transaction search exposes a match from an older week', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAdminTheme(),
        home: TransactionsScreen(repository: _Transactions()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('عضو جديد'), findsOneWidget);
    expect(find.text('عضو قديم ← متجر'), findsNothing);
    await tester.enterText(find.byType(TextField), 'عضو قديم');
    await tester.pumpAndSettle();
    expect(find.text('عضو قديم ← متجر'), findsOneWidget);
    expect(find.textContaining('عضو جديد'), findsNothing);
    expect(find.textContaining('الجمعة 2026-10-02'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
