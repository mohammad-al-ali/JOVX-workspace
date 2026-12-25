/// The partner's employees and their permissions. Permission names come from the server.
abstract final class JovxPartnerEmployeesStrings {
  static const title = 'الموظفون والصلاحيات';
  static const entrySubtitle = 'أضف موظفين وحدّد ما يستطيع كل منهم فعله';

  static const add = 'إضافة موظف';
  static const empty = 'لا يوجد موظفون بعد.';
  static const emptySubtitle = 'أضف موظفاً ليبيع من حسابه الخاص، دون أن تعطيه رمزك السري.';
  static const active = 'نشط';
  static const stopped = 'موقوف';
  static const stoppedByAdministration = 'أوقفته الإدارة';
  static String administrationNote(String reason) => reason.isEmpty
      ? 'أوقفت إدارة JOVX هذا الموظف، ولا يعيد تفعيله إلا الإدارة.'
      : 'أوقفت إدارة JOVX هذا الموظف، ولا يعيد تفعيله إلا الإدارة. السبب: $reason';
  static const noPermissions = 'بلا صلاحيات';
  static String permissionCount(int count) => switch (count) {
    0 => noPermissions,
    1 => 'صلاحية واحدة',
    2 => 'صلاحيتان',
    <= 10 => '$count صلاحيات',
    _ => '$count صلاحية',
  };

  static const name = 'اسم الموظف';
  static const phone = 'رقم هاتف الموظف';
  static const phoneHelp = 'يسجّل الموظف الدخول بهذا الرقم.';
  static const pin = 'الرمز السري (6 أرقام)';
  static const pinConfirm = 'أعد كتابة الرمز السري';
  static const pinHelp = 'أعطِ الرمز للموظف وحده.';
  static const stores = 'المتجر';
  static const permissions = 'الصلاحيات';
  static const permissionsHelp = 'يستطيع الموظف فعل ما تفعّله هنا فقط.';
  static const required = 'هذا الحقل مطلوب.';
  static const pinSixDigits = 'الرمز السري 6 أرقام.';
  static const pinMismatch = 'الرمزان غير متطابقين.';
  static const storeRequired = 'اختر متجراً واحداً على الأقل.';
  static const noActiveStore = 'لا يمكن إضافة موظف قبل أن يكون متجرك مفعّلاً.';

  static const created = 'أُضيف الموظف.';
  static const savePermissions = 'حفظ الصلاحيات';
  static const permissionsSaved = 'حُفظت الصلاحيات.';
  static const changePin = 'تغيير الرمز السري';
  static const changePinHelp = 'سيخرج الموظف من حسابه، ثم يدخل بالرمز الجديد.';
  static const pinChanged = 'تغيّر الرمز السري.';
  static const stop = 'إيقاف الموظف';
  static const stopBody = 'سيخرج من حسابه فوراً ولن يستطيع الدخول حتى تعيد تفعيله.';
  static const stopConfirm = 'إيقاف';
  static const reactivate = 'إعادة تفعيل الموظف';
  static const reactivateBody = 'سيستطيع تسجيل الدخول والعمل بصلاحياته الحالية.';
  static const reactivateConfirm = 'تفعيل';
  static const stopDone = 'أُوقف الموظف.';
  static const reactivateDone = 'أُعيد تفعيل الموظف.';

  static const errors = <String, String>{
    'PHONE_ALREADY_REGISTERED': 'هذا الرقم مسجل في JOVX. استخدم رقماً آخر للموظف.',
    'INVALID_PHONE_NUMBER': 'رقم الهاتف غير صالح.',
    'PIN_TOO_WEAK': 'الرمز السري سهل التخمين. اختر رمزاً آخر.',
    'INVALID_EMPLOYEE_STORE': 'المتجر غير مفعّل الآن.',
    'EMPLOYEE_NOT_FOUND': 'لم يُعثر على الموظف.',
    'EMPLOYEE_SUSPENDED_BY_ADMINISTRATION': 'أوقفت الإدارة هذا الموظف، ولا يعيد تفعيله إلا الإدارة.',
    'PERMISSION_NOT_DELEGABLE': 'لا يمكنك منح إحدى هذه الصلاحيات. حدّث الصفحة وأعد المحاولة.',
    'INVALID_REQUEST': 'بعض البيانات غير صحيحة. راجع الحقول ثم أعد المحاولة.',
    'FORBIDDEN': 'إدارة الموظفين متاحة لمالك الحساب فقط.',
    'AUTH_REQUIRED': 'انتهت الجلسة. سجّل الدخول من جديد.',
    'NETWORK_ERROR': 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.',
  };
  static const createUnknown = 'لم يصل رد الخادم. راجع قائمة الموظفين قبل أن تعيد المحاولة، فقد يكون الموظف أُضيف.';
  static const unknownError = 'تعذر الحفظ الآن. حاول مرة أخرى.';
}
