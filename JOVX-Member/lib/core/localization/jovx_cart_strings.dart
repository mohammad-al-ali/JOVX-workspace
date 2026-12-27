/// Texts of the member's cart (Arabic, RTL).
abstract final class JovxCartStrings {
  static const title = 'سلتي';
  static const add = 'أضف للسلة';
  static const adding = 'جارٍ الإضافة...';
  static String added(int quantity) => 'أُضيف إلى سلتك (الكمية $quantity)';
  static const view = 'عرض السلة';

  static const noticeTitle = 'كيف تعمل السلة؟';
  static const noticeBody =
      'السلة قائمة بما تنوي شراءه، وليست حجزاً. يراها البائع عندما يمسح رمزك في متجره. '
      'وتُمسح منتجات المتجر تلقائياً بعد يوم من آخر إضافة، أو بعد الشراء منه.';
  static const noticeOk = 'فهمت';

  static const intro = 'أظهر رمزك للبائع في المتجر ليرى ما في سلتك. السلة ليست حجزاً.';
  static const empty = 'سلتك فارغة. أضف منتجات من صفحة المنتج.';
  static const retry = 'إعادة المحاولة';
  static const unavailable = 'غير متاح';
  static const outOfStock = 'نفدت الكمية، اسأل البائع';
  static const remove = 'حذف من السلة';
  static const increase = 'زيادة الكمية';
  static const decrease = 'إنقاص الكمية';
  static String hoursLeft(int hours) => 'تبقى في السلة $hours ساعة تقريباً';
  static const lessThanHour = 'تُمسح من السلة خلال أقل من ساعة';

  static const errors = <String, String>{
    'PRODUCT_NOT_AVAILABLE': 'هذا المنتج غير متاح الآن.',
    'PRODUCT_NOT_FOUND': 'هذا المنتج لم يعد موجوداً.',
    'CART_FULL': 'وصلت سلة هذا المتجر إلى الحد الأقصى.',
    'AUTH_REQUIRED': 'انتهت الجلسة. سجّل الدخول من جديد.',
    'NETWORK_ERROR': 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.',
  };
  static const unknownError = 'تعذر تحديث السلة الآن. حاول مرة أخرى.';
}
