/// Texts of the "my location" row and page on the account screen (Arabic, RTL).
abstract final class JovxMemberLocationStrings {
  static const title = 'موقعي';
  static const invite = 'اضغط لتحديد موقعك وحفظه';
  static String lastUpdate(String dateTime) => 'آخر تحديث: $dateTime';

  static const consentTitle = 'مشاركة موقعك؟';
  static const consentBody = 'تحفظ JOVX موقعك الحالي لتقديم أنسب العروض ولإعداد التقارير والإحصائيات.';
  static const consentAccept = 'أوافق';
  static const back = 'رجوع';

  static const saved = 'تم حفظ موقعك.';

  static const save = 'حفظ موقعي';
  static const noneTitle = 'لم تحفظ موقعك بعد';
  static const savedTitle = 'موقعك المحفوظ';
  static const mapCredit = '© OpenStreetMap contributors';
  static const update = 'تحديث';
  static const delete = 'حذف';
  static const deleteTitle = 'حذف موقعي المحفوظ؟';
  static const deleteBody = 'لن تحتفظ JOVX بموقعك بعد الحذف.';
  static const deleteConfirm = 'حذف';

  static const loadFailed = 'تعذر التحقق من موقعك المحفوظ.';
  static const retry = 'إعادة المحاولة';

  static const saveFailed = 'تعذر حفظ موقعك. حاول مرة أخرى.';
  static const deleteFailed = 'تعذر حذف موقعك. حاول مرة أخرى.';
  static const tooManyAttempts = 'محاولات كثيرة جداً. حاول لاحقاً.';
  static const waitAfterDelete = 'انتظر دقيقتين بعد الحذف ثم أعد المحاولة.';
}
