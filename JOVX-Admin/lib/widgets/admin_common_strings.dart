/// Arabic texts shared by the common widgets (Admin is Arabic-only).
///
/// Feature texts belong in `<feature>_strings.dart`; only words that every
/// screen needs live here.
abstract final class AdminCommonStrings {
  static const retry = 'إعادة المحاولة';
  static const cancel = 'إلغاء';
  static const confirm = 'تأكيد';
  static const next = 'الصفحة التالية';
  static const previous = 'الصفحة السابقة';
  static const loading = 'جارٍ التحميل…';

  static String page(int number) => 'صفحة $number';
}
