/// Arabic strings of the campaigns list.
abstract final class AdListStrings {
  static const search = 'ابحث عن حملة';
  static const clearSearch = 'مسح البحث';
  static const filterTooltip = 'تصفية';
  static const filterTitle = 'تصفية الحملات';
  static const places = 'أماكن الظهور';
  static const off = 'مطفأ';
  static const whoSees = 'من يرى إعلان النقاط؟';
  static const seenBy = 'من يراه';
  static const empty = 'لا توجد حملات هنا.';
  static const noMatch = 'لا توجد حملة بهذا الاسم.';
  static const loadFailed =
      'تعذر تحميل الإعلانات. تحقق من الاتصال وحاول مجددًا.';

  static String running(int count) => '$count تعمل';
}
