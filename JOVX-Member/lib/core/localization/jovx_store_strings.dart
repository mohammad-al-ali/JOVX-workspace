/// Words of the Store page: its list states and its filter sheet.
abstract final class JovxStoreStrings {
  static const allCategories = 'الكل';
  static const searchResults = 'نتائج البحث';
  static const partnerProducts = 'منتجات الشركاء';

  static const pointsStoreTitle = 'متجر النقاط';
  static const pointsStoreBody = 'مكافآت تستبدلها بنقاطك';

  static const loadFailedTitle = 'تعذر تحميل منتجات الشركاء';
  static const loadFailedBody = 'تحقق من الاتصال ثم أعد المحاولة.';
  static const retry = 'إعادة المحاولة';
  static const moreFailed = 'تعذر تحميل المزيد · إعادة المحاولة';

  static const myFavorites = 'مفضلتي';
  static const favoriteAdded = 'أضيف للمفضلة';
  static const favoriteRemoved = 'أزيل من المفضلة';
  static const favoriteFailed = 'تعذر تحديث المفضلة. حاول مرة ثانية.';
  static const favoriteProductGone = 'هذا المنتج لم يعد متاحًا.';
  static const favoritesEmptyTitle = 'لا توجد منتجات في مفضلتك';
  static const favoritesEmptyBody = 'اضغط على القلب في أي منتج ليظهر هنا.';
  static const showAllProducts = 'عرض كل المنتجات';

  // A category in sections, one per partner.
  static const sectionViewAll = 'عرض الكل';
  static String sectionProducts(int count) => switch (count) {
    1 => 'منتج واحد',
    2 => 'منتجان',
    <= 10 => '$count منتجات',
    _ => '$count منتجًا',
  };

  static const loginRequiredTitle = 'تسجيل الدخول مطلوب';
  static const loginRequiredBody = 'هذه الوظيفة متاحة لحساب عضو JOVX.';
  static const loginAction = 'تسجيل الدخول';

  static const noResultsTitle = 'لا توجد نتائج';
  static const noResultsBody = 'غيّر البحث أو التصنيف وحاول مرة ثانية.';
  static const clearSearchAndFilters = 'مسح البحث والفلاتر';

  static const emptyTitle = 'نعمل على تجهيز تجربة التسوق';
  static const emptyBody =
      'ستظهر المنتجات والتصنيفات هنا فور جاهزيتها، والخدمات الحالية تبقى متاحة.';
  static const emptyNote = 'الخدمات المتاحة مستمرة';

  static const filterTitle = 'رتّبها على كيفك';
  static const inStockOnly = 'متوفر فقط';
  static const orderTitle = 'الترتيب';
  static const orderAll = 'الكل';
  static const orderBiggestDiscount = 'أعلى خصم';
  static const orderLowestPrice = 'الأقل سعرًا';
  static const orderName = 'حسب الاسم';
  static const clearAll = 'مسح الكل';
  static const showResults = 'عرض النتائج';
}
