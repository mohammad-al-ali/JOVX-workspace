import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_history.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';
import 'package:jovx_flutter_clean/features/savings/presentation/savings_history_controller.dart';
import 'package:jovx_flutter_clean/features/savings/presentation/widgets/savings_hero.dart';
import 'package:jovx_flutter_clean/features/savings/presentation/widgets/savings_history_filters.dart';
import 'package:jovx_flutter_clean/features/savings/presentation/widgets/savings_transaction_card.dart';

const SavingsDay _today = (year: 2026, month: 12, day: 8);

SavingsTransaction _row(String id, {int saved = 100}) =>
    SavingsTransaction.fromJson({
      'id': id,
      'source': 'partner',
      'partner_name': 'متجر $id',
      'branch_name': 'متجر $id',
      'gross_syp': saved * 10,
      'discount_syp': saved,
      'net_syp': saved * 9,
      'status': 'confirmed',
      'confirmed_at': '2026-12-01T10:00:00Z',
    });

/// Answers from a list; each call is recorded, and [hold] keeps answers back
/// until released.
class _History implements SavingsHistoryRepository {
  _History(this.all);
  final List<SavingsTransaction> all;
  final calls = <(SavingsHistoryQuery, int, String?, String?)>[];
  final held = <Completer<void>>[];
  bool hold = false;
  bool fail = false;

  @override
  Future<SavingsHistoryPage> page(
    SavingsHistoryQuery query, {
    required SavingsDay today,
    int offset = 0,
    int limit = 30,
  }) async {
    final range = query.range(today);
    calls.add((
      query,
      offset,
      range.from == null ? null : savingsDayText(range.from!),
      range.to == null ? null : savingsDayText(range.to!),
    ));
    if (hold) {
      final gate = Completer<void>();
      held.add(gate);
      await gate.future;
    }
    if (fail) throw StateError('network');
    final matching = all
        .where((row) => row.partnerName.contains(query.text.trim()))
        .toList();
    return SavingsHistoryPage(
      items: matching.skip(offset).take(limit).toList(),
      matching: matching.length,
    );
  }
}

void main() {
  group('periods', () {
    String? from(SavingsPeriod period, [SavingsDay today = _today]) {
      final range = SavingsHistoryQuery(period: period).range(today);
      return range.from == null ? null : savingsDayText(range.from!);
    }

    test('each period starts where the member expects', () {
      expect(from(SavingsPeriod.all), isNull);
      expect(from(SavingsPeriod.thisMonth), '2026-12-01');
      expect(from(SavingsPeriod.last3Months), '2026-09-08');
      expect(from(SavingsPeriod.thisYear), '2026-01-01');
      // Three months before May 31st is February's last day.
      expect(
        from(SavingsPeriod.last3Months, (year: 2026, month: 5, day: 31)),
        '2026-02-28',
      );
      // Across a year boundary.
      expect(
        from(SavingsPeriod.last3Months, (year: 2027, month: 1, day: 15)),
        '2026-10-15',
      );
    });

    test('a custom period sends its own days; other periods drop them', () {
      final custom = const SavingsHistoryQuery().copyWith(
        period: SavingsPeriod.custom,
        from: (year: 2026, month: 11, day: 1),
        to: (year: 2026, month: 11, day: 30),
      );
      final range = custom.range(_today);
      expect(savingsDayText(range.from!), '2026-11-01');
      expect(savingsDayText(range.to!), '2026-11-30');
      final month = custom.copyWith(period: SavingsPeriod.thisMonth);
      expect(month.from, isNull);
      expect(month.to, isNull);
    });

    test('filter count leaves the search out', () {
      const query = SavingsHistoryQuery(
        text: 'شاورما',
        period: SavingsPeriod.thisYear,
        sort: SavingsSort.savingsDesc,
      );
      expect(query.filterCount, 2);
      expect(const SavingsHistoryQuery(text: 'x').filterCount, 0);
      expect(const SavingsHistoryQuery().isDefault, isTrue);
    });
  });

  group('controller', () {
    SavingsHistoryController make(_History repo) => SavingsHistoryController(
      repo,
      today: () => _today,
      debounce: const Duration(milliseconds: 10),
    );

    test('loads, pages, and stops at the last match', () async {
      final repo = _History([for (var i = 0; i < 45; i++) _row('$i')]);
      final controller = make(repo);
      await controller.load();
      expect(controller.rows, hasLength(30));
      expect(controller.matching, 45);
      expect(controller.hasMore, isTrue);
      await controller.loadMore();
      expect(controller.rows, hasLength(45));
      expect(repo.calls.last.$2, 30);
      expect(controller.hasMore, isFalse);
      await controller.loadMore();
      expect(repo.calls, hasLength(2));
    });

    test('typing waits for a pause, then searches once', () async {
      final repo = _History([_row('أ'), _row('ب')]);
      final controller = make(repo);
      await controller.load();
      controller.search('ب');
      controller.search('ب ');
      expect(repo.calls, hasLength(1));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(repo.calls, hasLength(2));
      expect(repo.calls.last.$1.text, 'ب ');
      expect(controller.rows.single.id, 'ب');
    });

    test('only the newest answer is kept', () async {
      final repo = _History([_row('أ'), _row('ب')])..hold = true;
      final controller = make(repo);
      final first = controller.load();
      final second = controller.apply(const SavingsHistoryQuery(text: 'ب'));
      // The newer request answers first, then the older one.
      repo.held[1].complete();
      await second;
      repo.held[0].complete();
      await first;
      expect(controller.rows.single.id, 'ب');
      expect(controller.matching, 1);
    });

    test('the period and order go to the server with the days', () async {
      final repo = _History([_row('1')]);
      final controller = make(repo);
      await controller.apply(
        const SavingsHistoryQuery(
          period: SavingsPeriod.thisMonth,
          sort: SavingsSort.amountDesc,
        ),
      );
      final call = repo.calls.single;
      expect(call.$1.sort.wire, 'AMOUNT_DESC');
      expect(call.$3, '2026-12-01');
      expect(call.$4, isNull);
      await controller.clearFilters();
      expect(repo.calls.last.$1.isDefault, isTrue);
    });

    test('a failure is shown, and a retry recovers', () async {
      final repo = _History([_row('1')])..fail = true;
      final controller = make(repo);
      await controller.load();
      expect(controller.failed, isTrue);
      expect(controller.rows, isEmpty);
      repo.fail = false;
      await controller.load();
      expect(controller.failed, isFalse);
      expect(controller.rows, hasLength(1));
    });
  });

  group('widgets', () {
    Widget host(Widget child) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    );

    testWidgets('the filter sheet returns the chosen period and order', (
      tester,
    ) async {
      SavingsHistoryQuery? result;
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showSavingsFilterSheet(
                context,
                const SavingsHistoryQuery(text: 'قهوة'),
                today: _today,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('savings-period-thisYear')));
      await tester.tap(find.byKey(const Key('savings-sort-savingsDesc')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('savings-filter-apply')));
      await tester.pumpAndSettle();
      expect(result!.text, 'قهوة');
      expect(result!.period, SavingsPeriod.thisYear);
      expect(result!.sort, SavingsSort.savingsDesc);
    });

    testWidgets('active filters show as removable chips with the count', (
      tester,
    ) async {
      SavingsHistoryQuery? changed;
      await tester.pumpWidget(
        host(
          SavingsResultsLine(
            query: const SavingsHistoryQuery(
              period: SavingsPeriod.thisMonth,
              sort: SavingsSort.amountDesc,
            ),
            matching: 3,
            loading: false,
            onChanged: (query) => changed = query,
          ),
        ),
      );
      expect(find.text('3 عمليات'), findsOneWidget);
      expect(find.text('هذا الشهر'), findsOneWidget);
      expect(find.text('الأكبر فاتورة'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('savings-active-period')),
          matching: find.byTooltip('إزالة الفلتر'),
        ),
      );
      expect(changed!.period, SavingsPeriod.all);
      expect(changed!.sort, SavingsSort.amountDesc);
    });

    testWidgets('a history row opens its details', (tester) async {
      await tester.pumpWidget(
        host(SavingsTransactionCard(row: _row('7', saved: 950))),
      );
      // The branch has the store's own name: written once.
      expect(find.text('متجر 7'), findsOneWidget);
      await tester.tap(find.byType(SavingsTransactionCard));
      await tester.pumpAndSettle();
      expect(find.text('قيمة الخصم'), findsOneWidget);
    });

    testWidgets('a family account sees only its own savings, no household total', (
      tester,
    ) async {
      final data = SavingsSnapshot.fromJson({
        'total_savings': 30000,
        'personal_savings': 10000,
        'family_total_savings': 30000,
        'is_family': true,
        'summary': {'confirmed_count': 2},
      });
      await tester.pumpWidget(host(
        SavingsHero(data: data, daysRemaining: 5),
      ));
      expect(find.text('توفيري أنا'), findsOneWidget);
      final total = tester.widget<Text>(
        find
            .descendant(
              of: find.byKey(const Key('savings-total')),
              matching: find.textContaining('10'),
            )
            .first,
      );
      expect(total.data, contains('10'));
      expect(total.data, isNot(contains('30')));
      // Owner decision 2026-12-20: no household total for the family member.
      expect(find.byKey(const Key('savings-family-total')), findsNothing);
      expect(find.text('توفير العائلة'), findsNothing);
      expect(find.textContaining('30'), findsNothing);
    });
  });
}
