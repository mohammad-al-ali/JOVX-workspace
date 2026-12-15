/// Texts of the family screens and the family part of the card screen (Arabic, RTL).
abstract final class JovxFamilyStrings {
  static const title = 'العائلة';

  // The account page of a family account (its own details are on the family page).
  static const accountPrivacyTitle = 'الخصوصية والشروط';
  static const accountPrivacySubtitle = 'سياسة الخصوصية وشروط الاستخدام';
  static const refresh = 'تحديث';
  static const back = 'رجوع';
  static const retry = 'إعادة المحاولة';
  static const cancel = 'إلغاء';
  static const loadFailed = 'تعذر تحميل بيانات العائلة.';
  static const loadCardFailed = 'تعذر تحميل أفراد العائلة.';
  static const cardSessionEnded = 'تعذر تحميل العائلة لأن الجلسة انتهت.';
  static const cardConnection = 'تعذر تحميل العائلة بسبب الاتصال.';

  static const walletTitleHolder = 'محفظة العائلة';
  static const walletTitleMember = 'محفظة العائلة المشتركة';
  static const holderSubtitle = 'أنت صاحب العضوية والبطاقة';
  static const holderBadge = 'أساسية';
  static const cardHolderFallback = 'صاحب البطاقة';
  static const youFallback = 'أنت';
  static const familySavings = 'توفير العائلة';
  static const yourSavings = 'توفيرك أنت';
  static const familyPoints = 'رصيد النقاط';

  static String holderIs(String name) => 'صاحب العضوية: $name';
  static String seatsUsed(int used, int slots) => '$used من $slots مقاعد مستخدمة';

  /// The seats line above the holder's list: how many are taken and how many are left.
  static String seatsLeft(int used, int slots) =>
      used >= slots ? '$used من $slots مقاعد' : '$used من $slots مقاعد · بقي ${slots - used}';
  static String money(String amount) => '$amount SYP';

  static const membersTitle = 'أفراد العائلة';
  static const membersNote =
      'كل فرد يدخل بحسابه الخاص ويشتري برمزه الخاص على بطاقتك. التوفير والنقاط تعود للمحفظة الأساسية.';
  static const emptyTitle = 'لم تضف أفراداً للعائلة بعد';
  static const emptyBody = 'أنشئ حساباً لكل فرد من عائلتك ليستفيد من عضويتك.';
  static const add = 'إضافة فرد للعائلة';
  static const seatsFull = 'اكتملت كل مقاعد العائلة في خطتك.';
  static const noSeats = 'خطتك الحالية لا تتضمن مقاعد للعائلة.';
  static const cardAdd = 'إضافة فرد';
  static const cardManage = 'إدارة';
  static const cardDetails = 'التفاصيل';
  static const cardEmptyHolder = 'أضف أفراد عائلتك للاستفادة من العضوية المشتركة.';
  static const cardEmptyMember = 'تفاصيل العائلة متاحة من صفحة إدارة العائلة.';
  static const memberDefaultName = 'فرد العائلة';
  static String addedOn(String date) => 'أُضيف في $date';
  static const resetPin = 'تغيير الرمز';
  static const remove = 'إزالة';
  static const pinChanged = 'تم تغيير رمز الدخول.';

  static const removeAction = 'إزالة الفرد';
  static String removeTitle(String name) => 'إزالة $name من العائلة؟';
  static const removeBody =
      'سيُغلق حسابه ويُحرَّر رقم هاتفه ومقعده، ولن يتمكن من الدخول أو الشراء ببطاقتك بعد الآن.';
  static const removed = 'تمت إزالة الفرد.';

  static const addTitle = 'إضافة فرد من العائلة';
  static const addIntro = 'أنت تختار رمز الدخول وتسلّمه للفرد مع رقم هاتفه.';
  static const name = 'الاسم';
  static const phone = 'رقم الهاتف';
  static const phoneExample = '0987 654 321';

  /// The `+963` is isolated left to right so the plus stays in front of it.
  static const phoneHelp = 'يُقبل مع \u2066+963\u2069 أو مع الصفر أو بدونهما.';
  static const pin = 'رمز الدخول (6 أرقام)';
  static const showPin = 'إظهار الرمز';
  static const hidePin = 'إخفاء الرمز';
  static const create = 'إنشاء الحساب';
  static const creating = 'جارٍ إنشاء الحساب…';
  static const creatingNote = 'لا تغلق الصفحة حتى يكتمل الإنشاء.';
  static const resetTitle = 'رمز دخول جديد';
  static const resetNote = 'يُسجَّل خروج الفرد من أجهزته، ويدخل بعدها بالرمز الجديد.';
  static const save = 'حفظ';
  static const saving = 'جارٍ الحفظ…';
  static const fillAll = 'أكمل الاسم والهاتف ورمز الدخول المكوّن من 6 أرقام.';
  static const nameRequired = 'اكتب اسم الفرد.';
  static const phoneRequired = 'اكتب رقم هاتف الفرد.';
  static const pinInvalid = 'رمز الدخول يجب أن يكون 6 أرقام.';

  static String createdTitle(String name) => 'تم إنشاء حساب $name';
  static const createdPhone = 'رقم الدخول';
  static const createdPin = 'رمز الدخول';
  static const createdNote =
      'سلّم الفرد الرقم والرمز، ويدخل من شاشة الدخول عبر «دخول فرد العائلة». لن يظهر الرمز مرة أخرى بعد إغلاق هذه الشاشة.';
  static const done = 'تم';

  static const policyTitle = 'كيف تعمل عضويتك العائلية؟';
  static const policyDiscounts = 'تشتري برمزك الخاص على بطاقة صاحب العضوية وتستفيد من الخصومات.';
  static const policyWallet = 'التوفير والنقاط يُسجَّلان في محفظة صاحب العضوية.';
  static const policyPoints = 'صرف النقاط والجوائز لصاحب العضوية فقط.';
  static const policyPin = 'إذا نسيت رمز الدخول، يغيّره لك صاحب العضوية.';
  static String planLine(String plan, int days) =>
      plan.isEmpty ? 'متبقٍ $days يوماً' : '$plan • متبقٍ $days يوماً';
  static const expiredNote = 'انتهت عضوية صاحب البطاقة. يمكنك الدخول لكن الشراء متوقف حتى التجديد.';

  /// The Arabic text for a server failure code.
  static String error(String code) {
    switch (code) {
      case 'AUTH_REQUIRED':
      case 'INVALID_SESSION':
        return 'انتهت جلسة الدخول.';
      case 'FAMILY_SLOTS_FULL':
        return 'اكتملت جميع مقاعد العائلة.';
      case 'MEMBERSHIP_EXPIRED':
        return 'انتهت عضويتك. جدّد العضوية لإضافة أفراد.';
      case 'PHONE_ALREADY_REGISTERED':
        return 'رقم الهاتف مسجل مسبقاً في JOVX.';
      case 'INVALID_PHONE_NUMBER':
        return 'رقم الهاتف غير صحيح.';
      case 'INVALID_REQUEST':
        return fillAll;
      case 'PIN_TOO_WEAK':
        return 'اختر رمزاً أقوى وتجنّب الأرقام المتكررة أو المتسلسلة.';
      case 'REQUEST_ID_REUSED':
        return 'تعذر إكمال الطلب. حاول مرة أخرى.';
      case 'BUSY':
        return 'عملية أخرى قيد التنفيذ. انتظر لحظة.';
      case 'RATE_LIMITED':
        return 'محاولات كثيرة. حاول لاحقاً.';
      case 'FAMILY_ACCOUNT_NOT_FOUND':
        return 'هذا الفرد غير موجود أو أُزيل سابقاً.';
      case 'NETWORK_TIMEOUT':
        return 'الاتصال بطيء. حاول مرة أخرى.';
      case 'NETWORK_ERROR':
        return 'تعذر الاتصال بالسيرفر.';
      default:
        return 'تعذر إكمال عملية العائلة.';
    }
  }
}
