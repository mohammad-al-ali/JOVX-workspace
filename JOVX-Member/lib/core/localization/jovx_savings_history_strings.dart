import '../../features/savings/domain/savings_history.dart';

/// Texts of the savings history: search, filter sheet and results line.
abstract final class JovxSavingsHistoryStrings {
  static const title = 'سجل التوفير';
  static const searchHint = 'ابحث باسم المتجر أو المنتج';
  static const clear = 'مسح البحث';
  static const filter = 'فلترة السجل';
  static const removeFilter = 'إزالة الفلتر';
  static const period = 'الفترة';
  static const sort = 'الترتيب';
  static const from = 'من';
  static const to = 'إلى';
  static const pickDay = 'اختر يوماً';
  static const clearAll = 'مسح الفلاتر';
  static const apply = 'عرض النتائج';
  static const loadFailed = 'تعذر تحميل السجل. اسحب للتحديث أو أعد المحاولة.';
  static const retry = 'إعادة المحاولة';
  static const empty = 'لا توجد عمليات بعد.';
  static const noMatch = 'لا توجد عمليات تطابق البحث والفلاتر.';
  static const loadMore = 'عرض المزيد';

  static String periodLabel(SavingsPeriod period) => switch (period) {
    SavingsPeriod.all => 'كل الفترات',
    SavingsPeriod.thisMonth => 'هذا الشهر',
    SavingsPeriod.last3Months => 'آخر 3 أشهر',
    SavingsPeriod.thisYear => 'هذه السنة',
    SavingsPeriod.custom => 'فترة محددة',
  };

  static String sortLabel(SavingsSort sort) => switch (sort) {
    SavingsSort.newest => 'الأحدث',
    SavingsSort.savingsDesc => 'الأكبر توفيراً',
    SavingsSort.amountDesc => 'الأكبر فاتورة',
  };

  static String day(SavingsDay day) => '${day.day}/${day.month}/${day.year}';

  static String customRange(SavingsDay? from, SavingsDay? to) {
    if (from != null && to != null) return '${day(from)} – ${day(to)}';
    if (from != null) return 'من ${day(from)}';
    if (to != null) return 'حتى ${day(to)}';
    return periodLabel(SavingsPeriod.custom);
  }

  static String results(int count) => switch (count) {
    0 => 'لا عمليات',
    1 => 'عملية واحدة',
    2 => 'عمليتان',
    <= 10 => '$count عمليات',
    _ => '$count عملية',
  };
}
