import '../domain/partner_file.dart';

/// Arabic texts of the partner file page (Admin has no localization layer).
abstract final class PartnerFileStrings {
  static const title = 'ملف الشريك';
  static const retry = 'إعادة المحاولة';
  static const back = 'رجوع';
  static const none = 'غير محدد';

  // The state banner at the top.
  static const pendingNote = 'هذا الشريك بانتظار التفعيل.';
  static const suspendedNote = 'هذا الشريك موقوف ولا يظهر للأعضاء.';
  static const terminatedNote = 'انتهت الشراكة مع هذا الشريك نهائيًا.';
  static String reason(String text) => 'السبب: $text';
  static const activate = 'تفعيل الشريك';
  static const activated = 'تم تفعيل الشريك.';

  // Account.
  static const accountSection = 'الحساب';
  static const owner = 'المالك';
  static const loginPhone = 'هاتف الدخول';
  static const contactPhone = 'واتساب التواصل';
  static const editContactPhone = 'تعديل رقم التواصل';

  // A message to the partner.
  static const sendMessage = 'إرسال رسالة للشريك';
  static const sendMessageNote = 'تصله إشعارًا داخل التطبيق';
  static String messageTitle(String name) => 'رسالة إلى «$name»';
  static const messageNote = 'تصل الرسالة إلى الشريك إشعارًا داخل تطبيقه.';
  static const messageSubject = 'عنوان الرسالة';
  static const messageBody = 'نص الرسالة';
  static const messageRequired = 'اكتب العنوان والنص.';
  static const messageSend = 'إرسال';
  static const messageSent = 'تم إرسال الرسالة للشريك.';
  static const messageNotRaised = 'لم تصل الرسالة: هذا النوع من الإشعارات موقوف أو الشريك غير فعّال.';

  // Terms.
  static const termsSection = 'شروط الشراكة';
  static const discount = 'الخصم الأدنى';
  static const editDiscount = 'تعديل الخصم';
  static const discountLabel = 'الخصم الأدنى';
  static const discountHelper = 'أقل خصم يحصل عليه العضو عند هذا الشريك.';
  static const discountRange = 'الخصم يجب أن يكون بين 0 و100%.';
  static const discountSaved = 'تم حفظ الخصم.';
  static const points = 'نسبة النقاط';
  static const tier = 'الرتبة';
  static const editTier = 'تعديل الرتبة';
  static const tierSaved = 'تم حفظ الرتبة.';
  static const save = 'حفظ';

  // Stores.
  static const storesSection = 'المتاجر';
  static const storeSection = 'المتجر';
  static const manageStore = 'إدارة المتجر';
  static const manageStoreNote = 'البيانات، ساعات العمل، الموقع والحالة';
  static const noStores = 'لا يوجد متجر مسجل لهذا الشريك.';
  static const hasLocation = 'له موقع على الخريطة';
  static const noLocation = 'بلا موقع على الخريطة';
  static String storeStatus(String wire) => switch (wire) {
    'ACTIVE' => 'نشط',
    'SUSPENDED' => 'موقوف',
    'PENDING' => 'بانتظار التفعيل',
    _ => wire,
  };

  // Wallet.
  static const wallet = 'محفظة الشريك';
  static const walletNote = 'الرصيد، الشحن والطلبات';

  // Employees.
  static const employeesSection = 'الموظفون';
  static const showEmployees = 'عرض الموظفين';
  static const noEmployees = 'لا يوجد موظفون لهذا الشريك.';
  static const employeesNote = 'الشريك هو من يضيف موظفيه ويحدد صلاحياتهم. الإدارة توقف الحساب أو ترفع إيقافها فقط.';
  static const employeeActive = 'فعّال';
  static const employeeStopped = 'موقوف';
  static const employeeStoppedByAdmin = 'أوقفته الإدارة';
  static const stopEmployee = 'إيقاف الحساب';
  static const liftEmployee = 'رفع الإيقاف';
  static String stopEmployeeTitle(String name) => 'إيقاف حساب «$name»';
  static const stopEmployeeBody = 'لن يستطيع هذا الموظف الدخول حتى ترفع الإدارة الإيقاف.';
  static const employeeStoppedDone = 'تم إيقاف حساب الموظف.';
  static const employeeLifted = 'تم رفع الإيقاف عن الموظف.';

  // Account actions.
  static const actionsSection = 'إجراءات الحساب';
  static const resetPin = 'إعادة تعيين الرمز السري';
  static const resetPinNote = 'للشريك الذي نسي رمزه';
  static const resetPinTitle = 'إعادة تعيين الرمز السري للشريك';
  static const resetPinBody =
      'سيُنشأ رمز سري جديد ويتوقف القديم فورًا، وتنتهي كل جلسات الشريك المفتوحة.';
  static const resetPinConfirm = 'إنشاء رمز سري جديد';
  static const newPinTitle = 'الرمز السري الجديد';
  static const newPinNote = 'أرسله للشريك الآن. لن يظهر مرة أخرى.';
  static const copy = 'نسخ';
  static const copied = 'تم النسخ.';
  static const done = 'تم';
  static String pinCopyText(String phone, String pin) => 'JOVX\nالهاتف: $phone\nالرمز السري الجديد: $pin';

  static const suspend = 'إيقاف الشريك';
  static const suspendNote = 'إيقاف مؤقت يمكن رفعه';
  static String suspendTitle(String name) => 'إيقاف «$name»';
  static const suspendBody = 'لن يظهر الشريك للأعضاء حتى ترفع الإيقاف.';
  static const suspended = 'تم إيقاف الشريك.';
  static const reactivate = 'رفع الإيقاف';
  static const reactivateNote = 'يعود الشريك فعّالًا';
  static String reactivateTitle(String name) => 'رفع الإيقاف عن «$name»؟';
  static const reactivateBody = 'يعود الشريك فعّالًا ويظهر للأعضاء من جديد.';
  static const reactivated = 'تم رفع الإيقاف.';

  static const terminate = 'إنهاء الشراكة';
  static const terminateNote = 'نهائي ولا يمكن التراجع عنه';
  static String terminateTitle(String name) => 'إنهاء الشراكة مع «$name»';
  static const terminateBody =
      'إجراء نهائي: لا يمكن إعادة تفعيل الشريك بعده. يحتاج صلاحية المدير العام.';
  static const terminated = 'تم إنهاء الشراكة.';

  static const reasonLabel = 'السبب';
  static const reasonRequired = 'اكتب السبب.';

  static String loadFailure(PartnerFileFailure reason) => switch (reason) {
    PartnerFileFailure.notFound => 'لم يعد هذا الشريك موجودًا. حدّث القائمة.',
    PartnerFileFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerFileFailure.forbidden => 'ليست لديك صلاحية عرض هذا الشريك.',
    PartnerFileFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    _ => 'تعذر تحميل ملف الشريك. حاول مجددًا.',
  };

  static String actionFailure(PartnerFileFailure reason) => switch (reason) {
    PartnerFileFailure.notFound => 'لم يعد موجودًا. حدّث الصفحة.',
    PartnerFileFailure.terminated => 'انتهت الشراكة مع هذا الشريك، ولا يمكن تغيير حالته.',
    PartnerFileFailure.notActivated => 'الشريك لم يُفعَّل بعد. فعّله أولًا.',
    PartnerFileFailure.notPending => 'لا يمكن تفعيل هذا الشريك في حالته الحالية.',
    PartnerFileFailure.reasonRequired => reasonRequired,
    PartnerFileFailure.weakPin => 'رفض الخادم هذا الرمز لأنه سهل التخمين. حاول مجددًا.',
    PartnerFileFailure.invalidDiscount => 'الخصم يقبل خانتين عشريتين كحد أقصى.',
    PartnerFileFailure.invalidRequest => 'البيانات المدخلة غير صالحة. راجعها وحاول مجددًا.',
    PartnerFileFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerFileFailure.forbidden => 'ليست لديك صلاحية هذا الإجراء.',
    PartnerFileFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    PartnerFileFailure.unknown => 'حدث خطأ غير متوقع. حاول مجددًا.',
  };
}

/// A percentage without a needless ".0".
String partnerPercentText(num value) =>
    '${value == value.roundToDouble() ? value.toInt() : value}%';
