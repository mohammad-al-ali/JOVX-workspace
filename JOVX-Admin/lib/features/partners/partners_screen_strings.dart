/// Arabic texts of the partners page layout.
abstract final class PartnersScreenStrings {
  static const listTitle = 'قائمة الشركاء';
  static const add = 'إضافة شريك';
  static const search = 'ابحث عن شريك';
  static const searchHint = 'الاسم أو الهاتف';
  static const all = 'الكل';
  static const clearFilters = 'مسح البحث والفلاتر';
  static const noPartners = 'لا يوجد شركاء بعد. ابدأ بزر «إضافة شريك».';
  static const previousPage = 'الصفحة السابقة';
  static const nextPage = 'الصفحة التالية';
  static String page(int number) => 'صفحة $number';
  static String discount(String percent) => 'خصم $percent';
  static String stores(int count) => switch (count) {
    1 => 'متجر واحد',
    2 => 'متجران',
    _ => '$count متاجر',
  };

  static const products = 'مراجعة المنتجات';
  static const logos = 'مراجعة الشعارات';
  static const topups = 'شحن المحافظ';
  static const returns = 'استرجاع النقاط';
  static const frozen = 'أرصدة المحافظ';
  static const pointsReport = 'تقرير النقاط';
  static const gifts = 'هدايا الشركاء الشهرية';
}
