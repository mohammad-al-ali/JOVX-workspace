/// Texts of membership renewal (owner decisions 2026-12-13), Arabic (RTL).
abstract final class JovxRenewalStrings {
  static const title = 'تجديد العضوية';
  static const refresh = 'تحديث';
  static const retry = 'إعادة المحاولة';
  static const loadFailed = 'تعذر تحميل تفاصيل التجديد. حاول التحديث.';
  static const confirmTitle = 'طلب تجديد العضوية؟';
  static const confirmSend = 'إرسال الطلب';
  static const back = 'رجوع';
  static const keepsDays = 'تُحفظ أيامك المتبقية ورقم عضويتك. إذا انتهت العضوية تبدأ المدة من اعتماد التجديد.';
  static const noAutomaticCharge = 'إرسال الطلب لا يمدد العضوية ولا يخصم مبلغًا تلقائيًا.';
  static const pending = 'طلبك بانتظار التحصيل واعتماد الإدارة';
  static const approved = 'تم اعتماد التجديد';
  static const rejected = 'لم يُعتمد طلب التجديد';
  static const request = 'طلب تجديد العضوية';
  static const requestAgain = 'طلب تجديد جديد';
  static const sending = 'جارٍ الإرسال…';
  static const unavailable = 'التجديد غير متاح لهذه العضوية حاليًا. تواصل مع خدمة العملاء.';
  static const support = 'التواصل مع خدمة العملاء';
  static const contactOnWhatsApp = 'تواصل عبر واتساب';

  static String months(int count) => switch (count) {
        1 => 'شهر إضافي',
        2 => 'شهران إضافيان',
        <= 10 => '$count أشهر إضافية',
        _ => '$count شهراً إضافياً',
      };
  static String price(String amount) => 'قيمة التجديد: $amount';
  static String currentEnd(String date) => 'الانتهاء الحالي: $date';
  static String previewEnd(String date) => 'الانتهاء المتوقع عند الاعتماد اليوم: $date';
  static String approvedEnd(String date) => 'الانتهاء المعتمد: $date';
  static String confirmBody(String months, String price) =>
      '$months مقابل $price.\nيبدأ التجديد بعد اعتماد الإدارة والتحصيل، مع حفظ الأيام المتبقية.';
  static String whatsAppUnavailable(String phone) =>
      'تعذر فتح واتساب. تواصل مع موظف التجديد على الرقم $phone';

  static String error(String code) => switch (code) {
        'FORBIDDEN' => 'التجديد متاح لصاحب العضوية الأساسية فقط.',
        'MEMBER_NOT_FOUND' => 'لا يمكن تجديد العضوية بحالتها الحالية. تواصل مع الإدارة.',
        'RENEWAL_QUOTE_CHANGED' => 'تغيّرت بيانات العضوية أو السعر. حدّث الصفحة وراجع التفاصيل مجددًا.',
        'PLAN_UNAVAILABLE' => 'خطة التجديد غير متاحة حاليًا.',
        'AUTH_REQUIRED' || 'INVALID_SESSION' => 'سجّل الدخول مجددًا لمتابعة التجديد.',
        _ => 'تعذر تأكيد النتيجة. حدّث الصفحة قبل إعادة المحاولة؛ الطلب المكرر لا يضيف مدة جديدة.',
      };

  /// The ready message the member sends to the staff member who renews.
  static String message({
    required String name,
    required String memberNumber,
    required String phone,
    required String expiresAt,
  }) =>
      'مرحباً، أرغب بتجديد عضويتي في JOVX.\n'
      'الاسم: $name\n'
      'رقم العضوية: $memberNumber\n'
      'رقم الهاتف: $phone\n'
      'تاريخ انتهاء العضوية: $expiresAt';
}
