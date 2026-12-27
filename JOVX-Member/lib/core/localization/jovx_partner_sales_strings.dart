/// Texts of the partner's point of sale: start, scan, invoice, receipt (Arabic, RTL).
abstract final class JovxPartnerSalesStrings {
  // Start
  static const startTitle = 'بيع جديد';
  static const startIntro = 'امسح رمز العضو أو بطاقته، ثم أنشئ الفاتورة. النقاط تُخصم من محفظة الشريك.';
  static const storeLabel = 'متجر البيع';
  static const scanButton = 'مسح رمز العضو';
  static const typeCodeLabel = 'أو اكتب الرمز';
  static const codeHint = 'رمز QR أو رمز البطاقة';
  static const continueButton = 'متابعة';
  static const scanning = 'جارٍ قراءة العضو...';
  static const scanPageTitle = 'امسح رمز العضو';
  static const scanPageHint = 'امسح رمز QR من تطبيق العضو، أو باركود بطاقته المطبوعة.';
  static const partnerInactive = 'حساب الشريك غير نشط، فالبيع متوقف.';
  static const noActiveStore = 'لا يوجد متجر نشط تعمل فيه. لا يمكن البيع الآن.';
  static const noScanRight = 'حسابك لا يملك صلاحية المسح والبيع. اطلب من صاحب الحساب إضافتها.';

  // Invoice
  static const invoiceTitle = 'فاتورة جديدة';
  static const cartTitle = 'من سلة العضو';
  static const otherProducts = 'باقي منتجات المتجر';
  static String requested(int n) => 'طلب العضو: $n';
  static const unavailable = 'غير متاح';
  static const aboveStock = 'الكمية أكبر من المخزون المسجّل. تأكد أنها موجودة أمامك.';
  static const freeTitle = 'خدمة أو منتج غير مدرج';
  static const addFreeLine = 'أضف خدمة أو منتجاً غير مدرج';
  static const freeName = 'اسم الخدمة أو المنتج';
  static const addLine = 'إضافة';
  static const removeLine = 'حذف السطر';
  static const timeLeft = 'المهلة المتبقية';
  static const expired = 'انتهت';
  static const expiredNotice = 'انتهت مهلة الفاتورة. ارجع وامسح العضو من جديد.';
  static const noProducts = 'لا توجد منتجات معتمدة وظاهرة في هذا المتجر. أضف منتجات من تبويب المنتجات.';
  static const outOfStock = 'نفد';
  static String stock(int n) => 'المخزون $n';
  static String memberPrice(String price) => '$price للعضو';
  static String pointsEach(String points) => '$points نقطة';
  static const grossLabel = 'المبلغ قبل الخصم (ل.س)';
  static const percentLabel = 'نسبة الخصم %';
  static String percentHelp(String min) => 'لا تقل عن الحد الأدنى $min%، ويمكنك زيادتها.';
  static const pointsLabel = 'نقاط أعلى (اختياري)';
  static const pointsHelp = 'اتركه فارغاً ليمنح الخادم الحد الأدنى. تُخصم النقاط من محفظتك.';
  static const approxNet = 'الصافي التقريبي';
  static const approxNote = 'تقريبي للعرض فقط. الخادم يحسب المبلغ والنقاط النهائية.';
  static const cartTotal = 'الإجمالي للعضو';
  static const confirmSale = 'تأكيد البيع';
  static const saving = 'جارٍ التسجيل...';
  static const confirmTitle = 'تأكيد البيع';
  static const confirmBody = 'ستُخصم النقاط من محفظتك ويحصل العضو عليها. لا تُلغى العملية بعد التأكيد إلا بموافقة العضو.';
  static const back = 'رجوع';
  static const confirm = 'تأكيد';

  // Receipt
  static const receiptTitle = 'إيصال البيع';
  static const justSold = 'تمت العملية';
  static const done = 'تم';
  static const requestCancel = 'طلب إلغاء العملية';
  static const cancelTitle = 'طلب إلغاء';
  static const cancelBody = 'يصل الطلب إلى العضو ولا تُلغى العملية إلا إذا وافق عليه.';
  static const cancelReason = 'السبب (اختياري)';
  static const cancelSend = 'إرسال الطلب';
  static const cancelSent = 'أُرسل طلب الإلغاء إلى العضو.';
  static const cancelPending = 'بانتظار موافقة العضو على الإلغاء';
  static const cancelRejected = 'رفض العضو طلب الإلغاء';
  static const cancelExpired = 'انتهت مهلة طلب الإلغاء';
  static const cancelledBadge = 'ملغاة';
  static const retry = 'إعادة المحاولة';

  // Server answers (error codes)
  static const errors = <String, String>{
    'MEMBER_SCAN_INVALID': 'الرمز غير صالح أو منتهٍ أو مستخدم. اطلب من العضو رمزاً جديداً.',
    'MEMBERSHIP_EXPIRED': 'انتهت عضوية هذا العضو، فلا يمكنه الشراء.',
    'CARD_NOT_ACTIVE': 'بطاقة العضو غير نشطة.',
    'SCAN_NOT_FOUND': 'لم نجد عملية المسح. امسح العضو من جديد.',
    'SCAN_ALREADY_USED': 'استُخدم هذا المسح في فاتورة سابقة. امسح العضو من جديد.',
    'SCAN_EXPIRED': 'انتهت مهلة الفاتورة. امسح العضو من جديد.',
    'FAMILY_ACCOUNT_REMOVED': 'أُزيل حساب هذا الفرد من العائلة.',
    'INSUFFICIENT_WALLET_BALANCE': 'رصيد محفظتك لا يكفي لنقاط هذه العملية. اشحن المحفظة أولاً.',
    'OUT_OF_STOCK': 'الكمية المطلوبة أكبر من المخزون.',
    'PRODUCT_NOT_AVAILABLE': 'أحد المنتجات لم يعد متاحاً للبيع.',
    'PRODUCT_NOT_FOUND': 'أحد المنتجات غير موجود في هذا المتجر.',
    'INVALID_SALE_LINES': 'أضف منتجاً أو سطراً واحداً على الأقل، وبحد أقصى خمسين سطراً.',
    'INVALID_AMOUNT': 'المبلغ غير صحيح.',
    'DISCOUNT_BELOW_MINIMUM': 'نسبة الخصم أقل من الحد الأدنى المسموح لشريكك.',
    'POINTS_BELOW_MINIMUM': 'النقاط أقل من الحد الأدنى المطلوب لهذه العملية.',
    'REQUEST_ID_REUSED': 'تعذر تسجيل العملية. ابدأ فاتورة جديدة.',
    'AUTH_REQUIRED': 'انتهت الجلسة. سجّل الدخول من جديد.',
    'NETWORK_ERROR': 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.',
  };
  static const forbidden = 'لا تملك صلاحية هذه العملية.';
  static const unknownError = 'تعذر إتمام العملية الآن. حاول مرة أخرى.';

  // A product sold beyond the counted stock.
  static const stockWarningTitle = 'تنبيه: الكمية المسجّلة في المخزون لا تكفي';
  static String stockWarningLine(String name, int requested, int available) =>
      '$name: بيع $requested والمتوفر في المخزون كان $available. صارت الكمية صفراً ولم يعد المنتج ظاهراً للزبائن، فصحّح كميته من «منتجاتي».';
}
