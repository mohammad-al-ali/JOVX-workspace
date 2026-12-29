/// Arabic texts of the partners page layout.
abstract final class PartnersScreenStrings {
  static const filterTooltip = 'تصفية';
  static const filterTitle = 'تصفية الشركاء';
  static const toolsTooltip = 'أدوات الشركاء';
  static const clearSearch = 'مسح البحث';
  static const add = 'إضافة شريك';
  static const search = 'ابحث عن شريك';
  static const groupSettings = 'الإعدادات';
  static const tiers = 'رتب الشركاء';
  static const tiersDetail = 'رتبة كل شريك ومدتها';
  static const categoriesDetail = 'الأقسام التي تظهر بها المتاجر للأعضاء';
  static const all = 'الكل';
  static const noPartners = 'لا يوجد شركاء بعد. أضف أول شريك من زر الأدوات.';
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

  static const groupReviews = 'المراجعات';
  static const groupWallets = 'المحافظ والنقاط';
  static const groupRatings = 'التقييمات';

  static const productsDetail = 'منتجات أرسلها الشركاء للنشر';
  static const logosDetail = 'شعارات المتاجر الجديدة';
  static const topupsDetail = 'طلبات الشركاء لشحن محافظهم';
  static const returnsDetail = 'طلبات إرجاع نقاط من المحافظ';
  static const frozenDetail = 'رصيد كل شريك';
  static const pointsReportDetail = 'النقاط الآن وحسب الفترة';
  static const giftsDetail = 'هدية الشهر لكل شريك';
  static const ratingsDetail = 'آراء الأعضاء، مع إمكانية الإخفاء';
  static const reasonsDetail = 'ما يختاره العضو عند تقييم منخفض';
}
