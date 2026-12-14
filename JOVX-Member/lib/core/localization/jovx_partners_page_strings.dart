/// Texts of the partners page: chips, filters, sort, results line and cards
/// (Arabic, RTL). The search box texts are in `JovxPartnerSearchStrings`.
abstract final class JovxPartnersPageStrings {
  // Chips.
  static const all = 'الكل';
  static const featured = 'مميزون';

  // Filter button and sheet.
  static const filter = 'فلترة الشركاء';
  static const filterTitle = 'فلترة النتائج';
  static const tierTitle = 'المستوى';
  static const tierAny = 'كل المستويات';
  static const tierGold = 'ذهبي';
  static const tierSilver = 'فضي';
  static const tierBronze = 'برونزي';

  // Headings between the tiers in the list.
  static const tierSectionGold = 'الشركاء الذهبيون';
  static const tierSectionSilver = 'الشركاء الفضيون';
  static const tierSectionBronze = 'الشركاء البرونزيون';
  static const tierSectionOthers = 'باقي الشركاء';
  static const tierSectionExpanded = 'مفتوح';
  static const tierSectionCollapsed = 'مطوي';
  static const tierSectionCollapseHint = 'اضغط لطي القسم';
  static const tierSectionExpandHint = 'اضغط لفتح القسم';
  static const openNow = 'مفتوح الآن';
  static const favoritesOnly = 'المفضلة فقط';
  static const apply = 'تطبيق';
  static const clearAll = 'مسح الكل';
  static const removeFilter = 'إزالة الفلتر';

  // Sort.
  static const sortTitle = 'ترتيب الشركاء';
  static const sortAll = 'الكل';
  static const sortNearest = 'الأقرب';
  static const sortDiscount = 'الأعلى خصم';
  static const locating = 'نحدد موقعك';

  // Results line.
  static const map = 'الخريطة';
  static const mapTitle = 'شركاء JOVX على الخريطة';
  static const mapEmpty = 'عناوين الخريطة غير مضافة لهؤلاء الشركاء بعد.';

  static String partnersCount(int count) => switch (count) {
    0 => 'لا يوجد شركاء',
    1 => 'شريك واحد',
    2 => 'شريكان',
    <= 10 => '$count شركاء',
    _ => '$count شريكاً',
  };

  // Cards.
  static const distanceUnknown = 'المسافة غير محددة';
  static const addFavorite = 'إضافة للمفضلة';
  static const removeFavorite = 'إزالة من المفضلة';
  static const signInForFavorites = 'سجّل دخولك حتى تعرض المفضلة.';
  static const favoriteFailed = 'تعذر تحديث المفضلة. حاول مرة ثانية.';
  static const favoritePartnerGone = 'هذا الشريك لم يعد متاحًا.';

  // States.
  static const loadFailedTitle = 'تعذر تحميل الشركاء';
  static const loadFailedMessage = 'تحقق من الاتصال ثم أعد المحاولة.';
  static const retry = 'إعادة المحاولة';
  static const emptyTitle = 'ما لقينا نتائج مطابقة';
  static const emptySubtitle = 'جرّب تصنيفاً آخر أو امسح الفلاتر.';
  static const favoritesEmptyTitle = 'المفضلة فاضية حالياً';
  static const favoritesEmptySubtitle = 'اضغط القلب على أي شريك حتى تحفظه هون.';
}

/// Texts of Home's nearby partners card (Arabic, RTL).
abstract final class JovxNearbyPartnersStrings {
  static const title = 'شركاء قريبون';
  static const seeAll = 'عرض الكل';
  static const prompt = 'اعرض الشركاء الأقرب إليك';
  static const hint = 'نستخدم موقعك هذه المرة فقط لترتيب الشركاء حسب المسافة.';
  static const enable = 'تفعيل';
  static const locating = 'نحدد موقعك';
}
