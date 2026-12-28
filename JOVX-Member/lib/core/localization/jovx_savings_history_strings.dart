import '../../features/savings/domain/savings_history.dart';
import 'jovx_l10n.dart';

/// Texts of the savings history: search, filter sheet and results line.
abstract final class JovxSavingsHistoryStrings {
  static String get title => jovxL10n.savingsHistoryTitle;
  static String get searchHint => jovxL10n.savingsHistorySearchHint;
  static String get clear => jovxL10n.savingsHistoryClear;
  static String get filter => jovxL10n.savingsHistoryFilter;
  static String get removeFilter => jovxL10n.savingsHistoryRemoveFilter;
  static String get period => jovxL10n.savingsHistoryPeriod;
  static String get sort => jovxL10n.savingsHistorySort;
  static String get from => jovxL10n.savingsHistoryFrom;
  static String get to => jovxL10n.savingsHistoryTo;
  static String get pickDay => jovxL10n.savingsHistoryPickDay;
  static String get clearAll => jovxL10n.savingsHistoryClearAll;
  static String get apply => jovxL10n.savingsHistoryApply;
  static String get loadFailed => jovxL10n.savingsHistoryLoadFailed;
  static String get retry => jovxL10n.commonRetry;
  static String get empty => jovxL10n.savingsHistoryEmpty;
  static String get noMatch => jovxL10n.savingsHistoryNoMatch;
  static String get loadMore => jovxL10n.savingsHistoryLoadMore;

  static String periodLabel(SavingsPeriod period) => switch (period) {
    SavingsPeriod.all => jovxL10n.savingsHistoryPeriodLabelAll,
    SavingsPeriod.thisMonth => jovxL10n.savingsHistoryPeriodLabelThisMonth,
    SavingsPeriod.last3Months => jovxL10n.savingsHistoryPeriodLabelLast3Months,
    SavingsPeriod.thisYear => jovxL10n.savingsHistoryPeriodLabelThisYear,
    SavingsPeriod.custom => jovxL10n.savingsHistoryPeriodLabelCustom,
  };

  static String sortLabel(SavingsSort sort) => switch (sort) {
    SavingsSort.newest => jovxL10n.savingsHistorySortLabelNewest,
    SavingsSort.savingsDesc => jovxL10n.savingsHistorySortLabelSavingsDesc,
    SavingsSort.amountDesc => jovxL10n.savingsHistorySortLabelAmountDesc,
  };

  static String day(SavingsDay day) => '${day.day}/${day.month}/${day.year}';

  static String customRange(SavingsDay? from, SavingsDay? to) {
    if (from != null && to != null) return '${day(from)} – ${day(to)}';
    if (from != null) return jovxL10n.savingsHistoryFromDate(day(from));
    if (to != null) return jovxL10n.savingsHistoryCustomRange(day(to));
    return periodLabel(SavingsPeriod.custom);
  }

  static String results(int count) => switch (count) {
    0 => jovxL10n.savingsHistoryResults0,
    1 => jovxL10n.savingsHistoryResults1,
    2 => jovxL10n.savingsHistoryResults2,
    <= 10 => jovxL10n.savingsHistoryResults10(count),
    _ => jovxL10n.savingsHistoryResultsOther(count),
  };
}
