/// Texts of the partner area's home, tabs and account page (Arabic, RTL).
abstract final class JovxPartnerHomeStrings {
  // Bottom bar
  static const tabHome = 'الرئيسية';
  static const tabProducts = 'المنتجات';
  static const tabSell = 'بيع';
  static const tabWallet = 'المحفظة';
  static const tabStats = 'الإحصائيات';
  static const tabStore = 'متجري';
  static const sellSoon = 'البيع بمسح بطاقة العضو سيكون متاحاً قريباً.';
  static const sectionSoon = 'هذا القسم قيد النقل إلى الخادم الجديد وسيكون متاحاً قريباً.';

  // Wallet card
  static const walletLabel = 'رصيد محفظة النقاط';
  static const pointsUnit = 'نقطة';
  static const walletLow = 'الرصيد منخفض: اشحن المحفظة لتستمر مبيعاتك بمنح النقاط.';
  static const walletUnavailable = 'لا تملك صلاحية عرض المحفظة.';

  // Sales summary
  static const summaryTitle = 'ملخص المبيعات';
  static const today = 'اليوم';
  static const sevenDays = '7 أيام';
  static const thirtyDays = '30 يوماً';
  static const salesCount = 'عدد المبيعات';
  static const customers = 'العملاء';
  static const net = 'الصافي المقبوض';
  static const points = 'النقاط الممنوحة';
  static const discount = 'توفير الأعضاء';
  static const gross = 'قبل الخصم';
  static const currencyUnit = 'ل.س';

  // Top products
  static const topProductsTitle = 'الأكثر مبيعاً';
  static const topProductsEmpty = 'لا مبيعات منتجات في هذه الفترة.';
  static String pieces(String count) => '$count قطعة';

  // Recent sales
  static const recentTitle = 'آخر العمليات';
  static const recentEmpty = 'لا توجد عمليات بعد.';
  static const cancelled = 'ملغاة';
  static String earnedPoints(String points) => '+$points نقطة';

  // Statistics page
  static const statsTitle = 'لوحة الإحصائيات';
  static const contactPhoneEntry = 'رقم التواصل';
  static const contactPhoneEntrySubtitle = 'الرقم الذي يفتح عليه الأعضاء واتساب';
  static const ratingsEntry = 'تقييمات متجري';
  static const ratingsEntrySubtitle = 'ما كتبه الأعضاء ومتوسط التقييم';
  static const statsEntrySubtitle = 'تفاصيل مبيعاتك وعمليات البيع';
  static const salesListTitle = 'تفاصيل المبيعات';
  static const loadMore = 'عرض المزيد';
  static const saleDetails = 'تفاصيل العملية';
  static const member = 'العضو';
  static const memberNumber = 'رقم العضوية';
  static const seller = 'البائع';
  static const store = 'المتجر';
  static const date = 'التاريخ';
  static const items = 'المنتجات';
  static const noLines = 'لا توجد منتجات مسجلة لهذه العملية.';
  static const status = 'الحالة';
  static const statusDone = 'مكتملة';
  static String discountPercent(String value) => 'خصم $value%';
  static const close = 'إغلاق';

  // Errors
  static const loadFailed = 'تعذر تحميل هذا القسم.';
  static const network = 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.';
  static const forbidden = 'لا تملك صلاحية عرض هذا القسم.';
  static const sessionEnded = 'انتهت الجلسة. سجّل الدخول من جديد.';

  // Account page
  static const accountTitle = 'حسابي';
  static const roleOwner = 'صاحب الحساب';
  static const roleEmployee = 'موظف';
  static const signOut = 'تسجيل الخروج';
  static const signOutFailed = 'تعذر إنهاء الجلسة. أعد المحاولة.';
  static const defaultStore = 'المتجر';
}
