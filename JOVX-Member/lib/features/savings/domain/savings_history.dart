import 'savings_models.dart';

/// The order of the savings history; the server sorts.
enum SavingsSort {
  newest('NEWEST'),
  savingsDesc('SAVINGS_DESC'),
  amountDesc('AMOUNT_DESC');

  final String wire;
  const SavingsSort(this.wire);
}

/// The period choices of the filter sheet.
enum SavingsPeriod { all, thisMonth, last3Months, thisYear, custom }

/// A calendar day (no time), as the server reads it in Damascus time.
typedef SavingsDay = ({int year, int month, int day});

/// What the member asked the history for.
final class SavingsHistoryQuery {
  /// Store, partner or product name; blank for none.
  final String text;
  final SavingsPeriod period;

  /// Only for [SavingsPeriod.custom]; either may be null.
  final SavingsDay? from;
  final SavingsDay? to;
  final SavingsSort sort;

  const SavingsHistoryQuery({
    this.text = '',
    this.period = SavingsPeriod.all,
    this.from,
    this.to,
    this.sort = SavingsSort.newest,
  });

  /// The longest search text the server accepts.
  static const maxTextLength = 100;

  /// How many filters of the sheet are on (search not counted).
  int get filterCount =>
      (period == SavingsPeriod.all ? 0 : 1) +
      (sort == SavingsSort.newest ? 0 : 1);

  bool get isDefault => text.trim().isEmpty && filterCount == 0;

  SavingsHistoryQuery copyWith({
    String? text,
    SavingsPeriod? period,
    SavingsDay? from,
    SavingsDay? to,
    SavingsSort? sort,
  }) {
    final nextPeriod = period ?? this.period;
    final custom = nextPeriod == SavingsPeriod.custom;
    return SavingsHistoryQuery(
      text: text ?? this.text,
      period: nextPeriod,
      from: custom ? (from ?? this.from) : null,
      to: custom ? (to ?? this.to) : null,
      sort: sort ?? this.sort,
    );
  }

  /// The days sent to the server for [period], counted from [today] (the
  /// member's calendar day). Both inclusive; null means open.
  ({SavingsDay? from, SavingsDay? to}) range(SavingsDay today) =>
      switch (period) {
        SavingsPeriod.all => (from: null, to: null),
        SavingsPeriod.thisMonth => (
          from: (year: today.year, month: today.month, day: 1),
          to: null,
        ),
        SavingsPeriod.last3Months => (from: _monthsBack(today, 3), to: null),
        SavingsPeriod.thisYear => (
          from: (year: today.year, month: 1, day: 1),
          to: null,
        ),
        SavingsPeriod.custom => (from: from, to: to),
      };

  static SavingsDay _monthsBack(SavingsDay today, int months) {
    final first = DateTime.utc(today.year, today.month - months, 1);
    final lastDay = DateTime.utc(first.year, first.month + 1, 0).day;
    return (
      year: first.year,
      month: first.month,
      day: today.day > lastDay ? lastDay : today.day,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SavingsHistoryQuery &&
      other.text == text &&
      other.period == period &&
      other.from == from &&
      other.to == to &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(text, period, from, to, sort);
}

/// One page of the history: the matching purchases and how many match.
final class SavingsHistoryPage {
  final List<SavingsTransaction> items;
  final int matching;
  const SavingsHistoryPage({required this.items, required this.matching});
}

/// The history the server filters, sorts and pages.
abstract interface class SavingsHistoryRepository {
  Future<SavingsHistoryPage> page(
    SavingsHistoryQuery query, {
    required SavingsDay today,
    int offset = 0,
    int limit = 30,
  });
}

/// `YYYY-MM-DD`, as the server takes days.
String savingsDayText(SavingsDay day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
