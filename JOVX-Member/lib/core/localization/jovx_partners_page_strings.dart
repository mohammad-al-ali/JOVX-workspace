/// Texts of the partners page: chips, filters, sort, results line and cards
/// (Arabic, RTL). The search box texts are in `JovxPartnerSearchStrings`.
abstract final class JovxPartnersPageStrings {
  // Chips.
  static const all = 'الكل';
  static const featured = 'مميزون';

  // Headings between the tiers in the list.
  static const tierSectionGold = 'الشركاء الذهبيون';
  static const tierSectionSilver = 'الشركاء الفضيون';
  static const tierSectionBronze = 'الشركاء البرونزيون';
  static const tierSectionOthers = 'باقي الشركاء';
  static const tierSectionExpanded = 'مفتوح';
  static const tierSectionCollapsed = 'مطوي';
  static const tierSectionCollapseHint = 'اضغط لطي القسم';
  static const tierSectionExpandHint = 'اضغط لفتح القسم';

  // The heart beside the search box.
  static const favoritesOnly = 'المفضلة فقط';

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
  static const mapLoading = 'نحمّل مواقع الشركاء';
  static const mapFailedTitle = 'تعذر تحميل مواقع الشركاء';
  static const mapOpenPartner = 'فتح الشريك';
  static const mapYourLocation = 'موقعك';
  static const mapAttribution = '© OpenStreetMap contributors';
  static String mapTruncated(int shown) =>
      'نعرض أول $shown متجر فقط. ضيّق البحث لعرض البقية.';

  /// The partner page's button that opens the map on its stores.
  static const showOnMap = 'عرض على الخريطة';

  static String partnersCount(int count) => switch (count) {
    0 => 'لا يوجد شركاء',
    1 => 'شريك واحد',
    2 => 'شريكان',
    <= 10 => '$count شركاء',
    _ => '$count شريكاً',
  };

  // Cards.
  static const distanceUnknown = 'المسافة غير محددة';

  /// The capsule on a card that knows the distance: «يبعد 1.2 كم». [distance]
  /// is the text of `partnerDistanceText` («850 م», «1.2 كم»).
  static String distanceAway(String distance) => 'يبعد $distance';
  static const addFavorite = 'إضافة للمفضلة';
  static const removeFavorite = 'إزالة من المفضلة';

  /// Tooltip of the heart on a partner page's cover.
  static const coverAddFavorite = 'إضافة إلى المفضلة';
  static const signInForFavorites = 'سجّل دخولك حتى تعرض المفضلة.';
  static const favoriteFailed = 'تعذر تحديث المفضلة. حاول مرة ثانية.';
  static const favoritePartnerGone = 'هذا الشريك لم يعد متاحًا.';

  // States.
  static const loadFailedTitle = 'تعذر تحميل الشركاء';
  static const loadFailedMessage = 'تحقق من الاتصال ثم أعد المحاولة.';
  static const moreFailed = 'تعذر تحميل المزيد من الشركاء';
  static const retry = 'إعادة المحاولة';
  static const emptyTitle = 'ما لقينا نتائج مطابقة';
  static const emptySubtitle = 'جرّب تصنيفاً آخر أو غيّر كلمة البحث.';
  static const favoritesEmptyTitle = 'المفضلة فاضية حالياً';
  static const favoritesEmptySubtitle = 'اضغط القلب على أي شريك حتى تحفظه هون.';

  /// A member's page shown to a partner as a preview: the buttons do nothing.
  static const previewOnly = 'هذه معاينة لصفحتك كما يراها العضو، والأزرار لا تعمل فيها.';

  /// A member on a partner's «المتجر» tab, when no product is shown yet.
  static const noProductsTitle = 'لا توجد منتجات متاحة حالياً';
  static const noProductsSubtitle = 'لم يعرض هذا الشريك منتجات بعد. تفقّد صفحته لاحقاً.';

  /// The partner on its own page, when no product is shown to members yet.
  static const ownerNoProductsTitle = 'لا توجد منتجات ظاهرة للأعضاء بعد';
  static const ownerNoProductsSubtitle =
      'تظهر هنا المنتجات التي وافقت عليها الإدارة. المنتجات الجديدة تظهر بعد الموافقة، والمنتج الذي نفدت كميته لا يظهر.';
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
