import '../domain/member_directory.dart';

/// Texts of the members list and the member file (Arabic, RTL).
abstract final class MemberStrings {
  // The list.
  static const searchLabel = 'الاسم، الهاتف أو رقم العضوية';
  static const clearSearch = 'مسح البحث';
  static const filterTooltip = 'تصفية';
  static const filterTitle = 'تصفية الأعضاء';
  static const retry = 'إعادة المحاولة';
  static const empty = 'لا توجد عضويات مطابقة للبحث والتصفية';
  static const recentOnly =
      'تُعرض أحدث العضويات فقط. استخدم البحث للوصول إلى عضو آخر.';
  static const noName = 'بدون اسم';
  static const noInitial = '؟';
  static const member = 'عضو';
  static const cardSuspended = 'البطاقة موقوفة';
  static const notClaimed = 'لم يفعّل العضو حسابه بعد';

  static String filter(MemberFilter filter) => switch (filter) {
    MemberFilter.all => 'الكل',
    MemberFilter.active => 'فعالة',
    MemberFilter.expired => 'منتهية',
    MemberFilter.cardSuspended => cardSuspended,
  };

  static String state(MembershipState state) => switch (state) {
    MembershipState.active => 'فعالة',
    MembershipState.expired => 'منتهية',
    MembershipState.unknown => 'غير معروفة',
  };

  static String expiry(String date) => 'الانتهاء: $date';
  static String stale(String error) =>
      'تعذر التحديث؛ المعروض آخر بيانات محمّلة. $error';

  // The member file.
  static const fileTitle = 'ملف العضو';
  static const refreshFile = 'تحديث ملف العضو';
  static const sectionDetails = 'البيانات';
  static const sectionCard = 'البطاقة';
  static const sectionFamily = 'العائلة';
  static const membership = 'العضوية';
  static const claimed = 'الحساب: فعّله العضو';
  static const waitingClaim = 'الحساب: بانتظار تفعيل العضو';
  static const memberRenewals = 'طلبات تجديد هذا العضو';
  static const suspendCard = 'إيقاف بطاقة العضو';
  static const suspendTitle = 'إيقاف بطاقة العضو؟';
  static const suspendBody =
      'ستتوقف البطاقة ورموز المسح النشطة لهذا العضو. يمكنك إعادة تفعيلها من ملف العضو.';
  static const suspendConfirm = 'إيقاف البطاقة';
  static const suspended = 'تم إيقاف البطاقة.';
  static const reactivateCard = 'إعادة تفعيل البطاقة';
  static const reactivateTitle = 'إعادة تفعيل البطاقة؟';
  static const reactivateBody =
      'ستعمل البطاقة نفسها من جديد عند المسح. تأكد أنها مع العضو.';
  static const reactivated = 'عادت البطاقة للعمل.';
  static const replaceCard = 'استبدال البطاقة';
  static const replaceNote =
      'تتوقف البطاقة القديمة للأبد. العضوية والنقاط والرمز السري تبقى كما هي.';
  static const newCard = 'البطاقة الجديدة';
  static const newRecoveryCode = 'رمز الاسترداد مع البطاقة الجديدة (اختياري)';
  static const newRecoveryCodeHelp =
      'إذا تركته فارغًا يبقى رمز الاسترداد القديم.';
  static const replaceConfirm = 'استبدال';
  static const replaced = 'تم ربط البطاقة الجديدة وإيقاف القديمة.';
  static const edit = 'تعديل الاسم والهاتف';
  static const editNote =
      'يدخل العضو بالرقم الجديد من الآن، والرمز السري يبقى كما هو.';
  static const nameLabel = 'اسم العضو';
  static const phoneLabel = 'رقم الهاتف';
  static const required = 'هذا الحقل مطلوب.';
  static const save = 'حفظ';
  static const cancel = 'رجوع';
  static const edited = 'تم حفظ بيانات العضو.';
  static const delete = 'حذف العضو نهائيًا';
  static String deleteTitle(String name) => 'حذف $name نهائيًا؟';
  static const deleteBody =
      'يُمحى الاسم والهاتف وتضيع النقاط وتتوقف البطاقة وحسابات العائلة. لا يمكن التراجع عن الحذف.';
  static const deleteConfirm = 'حذف نهائي';
  static const deleted = 'تم حذف العضو.';
  static const resetPin = 'رمز سري جديد للعضو';
  static const resetPinTitle = 'تعيين رمز سري جديد؟';
  static const resetPinBody =
      'للعضو الذي نسي رمزه، بعد أن تتأكد من هويته. يتوقف الرمز القديم ورمز الاسترداد فورًا، '
      'ويخرج العضو من كل أجهزته ثم يدخل بالرمز الجديد.';
  static const resetPinConfirm = 'إنشاء رمز جديد';
  static const newPinTitle = 'الرمز السري الجديد';
  static const newPinNote = 'أرسله للعضو الآن. لن يظهر مرة أخرى.';
  static const copy = 'نسخ';
  static const copied = 'تم النسخ.';
  static const done = 'تم';
  static String pinCopyText(String phone, String pin) =>
      'JOVX\nالهاتف: $phone\nالرمز السري الجديد: $pin';
  static const linkedCard = 'البطاقة المرتبطة';
  static const noCard = 'لا توجد بطاقة مرتبطة';
  static const family = 'أفراد العائلة';
  static const noFamily = 'لا يوجد أفراد عائلة مرتبطون';
  static const familyMember = 'فرد عائلة';

  static String plan(String name) => 'الخطة: $name';
  static String starts(String date) => 'البداية: $date';
  static String batch(String label) => 'الدفعة: $label';
  static String assignedAt(String date) => 'تاريخ الربط: $date';
  static String suspendedAt(String date) => 'تاريخ الإيقاف: $date';
  static String addedAt(String date) => 'أضيف في: $date';
  static String slots(int used, int slots) =>
      'المقاعد المستخدمة: $used من $slots';

  static String cardStatus(MemberCardStatus status) => switch (status) {
    MemberCardStatus.inStock => 'في المخزون',
    MemberCardStatus.assigned => 'مرتبطة',
    MemberCardStatus.suspended => 'موقوفة',
    MemberCardStatus.unknown => 'غير معروفة',
  };

  // Failures.
  static String listFailure(MemberDirectoryFailure reason) =>
      _shared(reason) ?? 'تعذر تحميل الأعضاء.';
  static String fileFailure(MemberDirectoryFailure reason) =>
      _shared(reason) ?? 'تعذر تحميل ملف العضو.';
  static String familyFailure(MemberDirectoryFailure reason) =>
      _shared(reason) ?? 'تعذر تحميل أفراد العائلة.';
  static String suspensionFailure(MemberDirectoryFailure reason) =>
      _shared(reason) ??
      'تعذر تأكيد الإيقاف. حدّث ملف العضو قبل إعادة المحاولة.';

  static String changeFailure(MemberDirectoryFailure reason) =>
      _shared(reason) ?? 'لم يتأكد الحفظ. حدّث ملف العضو قبل إعادة المحاولة.';

  static String pinFailure(MemberDirectoryFailure reason) =>
      _shared(reason) ?? 'لم يتأكد تغيير الرمز. أعد المحاولة: كل محاولة تنشئ رمزًا جديدًا.';

  static String? _shared(MemberDirectoryFailure reason) => switch (reason) {
    MemberDirectoryFailure.network =>
      'تعذر الاتصال بالخادم. تحقق من الاتصال ثم أعد المحاولة.',
    MemberDirectoryFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    MemberDirectoryFailure.forbidden => 'ليست لديك صلاحية إدارة الأعضاء.',
    MemberDirectoryFailure.memberNotFound =>
      'العضو غير موجود. حدّث قائمة الأعضاء.',
    MemberDirectoryFailure.cardNotActive =>
      'لا توجد بطاقة فعالة لهذا العضو: غير مرتبطة أو موقوفة من قبل.',
    MemberDirectoryFailure.pinTooWeak => 'الرمز سهل التخمين. أعد المحاولة.',
    MemberDirectoryFailure.memberNotClaimed => 'لم يفعّل العضو حسابه بعد، فلا رمز له.',
    MemberDirectoryFailure.cardNotSuspended =>
      'البطاقة ليست موقوفة. حدّث ملف العضو.',
    MemberDirectoryFailure.cardNotAvailable =>
      'هذه البطاقة مستخدمة من قبل. امسح بطاقة جديدة.',
    MemberDirectoryFailure.invalidCardCode => 'هذا ليس رمز بطاقة JOVX.',
    MemberDirectoryFailure.invalidRecoveryCode =>
      'رمز الاسترداد غير صحيح. اكتبه كما هو مطبوع مع البطاقة.',
    MemberDirectoryFailure.phoneTaken => 'رقم الهاتف مسجل لحساب آخر.',
    MemberDirectoryFailure.invalidDetails =>
      'تحقق من الاسم ورقم الهاتف. الرقم سوري، أو مع رمز الدولة.',
    MemberDirectoryFailure.unknown => null,
  };
}
