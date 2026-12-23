/// Texts of the partner's points wallet (Arabic, RTL).
abstract final class JovxPartnerWalletStrings {
  static const title = 'محفظة النقاط';
  static const balanceLabel = 'الرصيد المتاح';
  static const pointsUnit = 'نقطة';
  static const pointValue = 'النقطة = 1 ل.س';
  static String held(String n) => 'محجوز لطلبات إرجاع: $n';
  static String low(String threshold) => 'رصيدك أقل من $threshold نقطة. اشحن المحفظة لتستمر في منح النقاط.';
  static const frozen = 'المحفظة مجمّدة لأن حساب الشريك غير نشط. يعود الرصيد كاملاً عند التفعيل.';
  static const requestTopup = 'طلب شحن';
  static const requestRefund = 'طلب إرجاع';
  static const requestsTitle = 'الطلبات';
  static const requestsEmpty = 'لا توجد طلبات بعد.';
  static const ledgerTitle = 'حركات الرصيد';
  static const ledgerEmpty = 'لا توجد حركات بعد.';
  static const retry = 'إعادة المحاولة';

  // Request sheet
  static const topupTitle = 'طلب شحن المحفظة';
  static const refundTitle = 'طلب إرجاع نقاط';
  static const topupHelp = 'أدخل عدد النقاط ثم أرسل الطلب. سيفتح واتساب برسالة جاهزة للإدارة، والدفع والاتفاق يتمان معها هناك، ثم تشحن الإدارة محفظتك.';
  static const topupSendWhatsapp = 'إرسال الطلب ومتابعة عبر واتساب';
  static String topupMessage(String partnerName, int points) =>
      'مرحباً، أنا $partnerName (شريك في JOVX). أرغب بشحن محفظتي بمقدار $points نقطة.';
  static const topupSentNoWhatsapp =
      'أُرسل طلب الشحن إلى الإدارة. لم يُحدَّد رقم واتساب للشحن بعد، ستتواصل معك الإدارة.';
  static const topupSentWhatsappFailed =
      'أُرسل طلب الشحن إلى الإدارة، لكن تعذر فتح واتساب. تواصل مع الإدارة وأخبرها بعدد النقاط.';
  static const topupNote = 'طلب عبر واتساب';
  static const refundHelp = 'تُحجز النقاط فور إرسال الطلب حتى تقرر الإدارة.';
  static const amountLabel = 'عدد النقاط';
  static const methodLabel = 'طريقة الدفع';
  static const refundMethodLabel = 'طريقة استلام المبلغ';
  static const referenceLabel = 'رقم الحوالة أو المرجع (اختياري)';
  static const noteLabel = 'ملاحظة (اختياري)';
  static const send = 'إرسال الطلب';
  static const sending = 'جارٍ الإرسال...';
  static const cancel = 'إلغاء';
  static String range(String min, String max) => 'من $min إلى $max نقطة';
  static String moreThanBalance(String balance) => 'أكثر من الرصيد المتاح ($balance)';
  static const amountInvalid = 'أدخل عدداً صحيحاً موجباً.';
  static const topupSent = 'أُرسل طلب الشحن إلى الإدارة. أكمل الاتفاق والدفع معها على واتساب.';
  static const refundSent = 'أُرسل طلب الإرجاع، وحُجزت النقاط حتى قرار الإدارة.';

  static const methods = <String, String>{
    'cash': 'نقداً',
    'transfer': 'حوالة',
    'shamCash': 'شام كاش',
    'other': 'أخرى',
  };

  static const statuses = <String, String>{
    'pending': 'بانتظار الإدارة',
    'approved': 'تمت الموافقة',
    'rejected': 'مرفوض',
  };

  static const kinds = <String, String>{
    'topupApproved': 'شحن بموافقة الإدارة',
    'directTopup': 'شحن مباشر من الإدارة',
    'refundHeld': 'حجز نقاط لطلب إرجاع',
    'refundReleased': 'فك حجز نقاط',
    'salePoints': 'نقاط منحتها لعضو',
    'salePointsReturned': 'نقاط عادت بعد إلغاء بيع',
    'other': 'حركة أخرى',
  };

  static String reason(String text) => 'السبب: $text';
  static String payout(String method) => 'يُصرف: $method';

  static const errors = <String, String>{
    'TOPUP_OUT_OF_LIMITS': 'عدد النقاط خارج الحدود المسموح بها للشحن.',
    'INSUFFICIENT_BALANCE': 'الرصيد المتاح لا يكفي لهذا الإرجاع.',
    'PARTNER_NOT_ACTIVE': 'حساب الشريك غير نشط، فلا يمكن إرسال طلبات.',
    'FORBIDDEN': 'لا تملك صلاحية هذه العملية.',
    'REQUEST_ID_REUSED': 'تعذر تسجيل الطلب. أعد فتح النموذج وحاول من جديد.',
    'AUTH_REQUIRED': 'انتهت الجلسة. سجّل الدخول من جديد.',
    'NETWORK_ERROR': 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.',
  };
  static const loadFailed = 'تعذر تحميل المحفظة.';
  static const unknownError = 'تعذر إتمام الطلب الآن. حاول مرة أخرى.';
}
