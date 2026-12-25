import '../domain/partner_store.dart';

/// Arabic texts of the store management pages (Admin has no localization layer).
abstract final class PartnerStoreStrings {
  static const title = 'إدارة المتجر';
  static const none = 'غير محدد';
  static const back = 'رجوع';
  static const save = 'حفظ';
  static const saving = 'جارٍ الحفظ…';

  static const manage = 'إدارة المتجر';
  static const manageNote = 'البيانات، ساعات العمل والحالة';

  // State.
  static const suspendedNote = 'هذا المتجر موقوف ولا يظهر للأعضاء.';
  static const pendingNote = 'يُفعَّل هذا المتجر مع تفعيل الشريك.';
  static String status(String wire) => switch (wire) {
    'ACTIVE' => 'نشط',
    'SUSPENDED' => 'موقوف',
    'PENDING' => 'بانتظار التفعيل',
    _ => wire,
  };

  // Details.
  static const detailsSection = 'بيانات المتجر';
  static const name = 'اسم المتجر';
  static const category = 'التصنيف';
  static const city = 'المدينة';
  static const area = 'المنطقة';
  static const addressDetails = 'تفاصيل العنوان';
  static const phone = 'هاتف المتجر';
  static const description = 'الوصف';
  static const links = 'الروابط';
  static const instagram = 'إنستغرام';
  static const facebook = 'فيسبوك';
  static const website = 'الموقع الإلكتروني';
  static const edit = 'تعديل بيانات المتجر';
  static const editTitle = 'تعديل بيانات المتجر';
  static const saved = 'تم حفظ بيانات المتجر.';

  // Edit form.
  static const basicsSection = 'الأساسيات';
  static const nameHelper = 'يظهر للأعضاء في قائمة المتاجر.';
  static const nameRequired = 'أدخل اسم المتجر.';
  static const categoryRequired = 'اختر التصنيف.';
  static const descriptionLabel = 'الوصف (اختياري)';
  static const descriptionHelper = 'جملة أو جملتان عن المتجر وما يقدمه.';
  static const addressSection = 'العنوان';
  static const cityRequired = 'اختر المدينة.';
  static const areaRequired = 'اختر المنطقة.';
  static const pickCityFirst = 'اختر المدينة أولًا.';
  static const addressDetailsLabel = 'تفاصيل العنوان (اختياري)';
  static const contactSection = 'التواصل والروابط';
  static const phoneLabel = 'هاتف المتجر (اختياري)';
  static const phoneHelper = 'يظهر للأعضاء في صفحة المتجر. ليس رقم دخول الشريك.';
  static const instagramLabel = 'رابط إنستغرام (اختياري)';
  static const facebookLabel = 'رابط فيسبوك (اختياري)';
  static const websiteLabel = 'رابط الموقع (اختياري)';
  static const linkHelper = 'اتركه فارغًا لحذف الرابط.';
  static const fixFields = 'راجع الحقول المعلّمة بالأحمر.';
  static const discardTitle = 'تجاهل التعديلات؟';
  static const discardBody = 'لم تُحفظ التعديلات بعد.';
  static const discardConfirm = 'خروج';

  // Hours.
  static const hoursSection = 'ساعات العمل';
  static const noHours = 'لم تُحدَّد ساعات العمل بعد.';
  static const editHours = 'تعديل ساعات العمل';
  static const hoursTitle = 'ساعات العمل';
  static const hoursIntro = 'بتوقيت دمشق. إذا كان الإغلاق قبل الفتح فالمتجر يعمل حتى بعد منتصف الليل.';
  static const closed = 'مغلق';
  static const open = 'مفتوح';
  static const opens = 'يفتح';
  static const closes = 'يغلق';
  static const pastMidnight = 'حتى بعد منتصف الليل';
  static const sameTimes = 'وقت الفتح والإغلاق لا يكونان متساويين.';
  static const copyToAll = 'تطبيق ساعات أول يوم على كل الأيام';
  static const hoursSaved = 'تم حفظ ساعات العمل.';
  static String range(String opens, String closes) => '$opens – $closes';
  static String weekday(int iso) => switch (iso) {
    1 => 'الاثنين',
    2 => 'الثلاثاء',
    3 => 'الأربعاء',
    4 => 'الخميس',
    5 => 'الجمعة',
    6 => 'السبت',
    _ => 'الأحد',
  };

  // Map.
  static const mapSection = 'الموقع على الخريطة';
  static const hasLocation = 'له موقع على الخريطة';
  static const noLocation = 'بلا موقع على الخريطة: لا تظهر للأعضاء المسافة إليه.';
  static const editLocation = 'تحديد الموقع على الخريطة';

  // Status actions.
  static const stateSection = 'حالة المتجر';
  static const suspend = 'إيقاف المتجر';
  static const suspendActionNote = 'يختفي من عند الأعضاء حتى تعيد تفعيله';
  static String suspendTitle(String name) => 'إيقاف «$name»؟';
  static const suspendBody =
      'لن يظهر المتجر للأعضاء، والموظفون المعيَّنون له وحده لن يستطيعوا الدخول حتى تعيد تفعيله.';
  static const suspendedDone = 'تم إيقاف المتجر.';
  static const reactivate = 'إعادة تفعيل المتجر';
  static const reactivateNote = 'يعود ظاهرًا للأعضاء';
  static String reactivateTitle(String name) => 'إعادة تفعيل «$name»؟';
  static const reactivateBody = 'يعود المتجر ظاهرًا للأعضاء.';
  static const reactivated = 'تم تفعيل المتجر.';

  static String loadFailure(PartnerStoreFailure reason) => switch (reason) {
    PartnerStoreFailure.notFound => 'لم يعد هذا المتجر موجودًا. ارجع وحدّث ملف الشريك.',
    PartnerStoreFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerStoreFailure.forbidden => 'ليست لديك صلاحية عرض هذا المتجر.',
    PartnerStoreFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    _ => 'تعذر تحميل بيانات المتجر. حاول مجددًا.',
  };

  static String actionFailure(PartnerStoreFailure reason) => switch (reason) {
    PartnerStoreFailure.notFound => 'لم يعد هذا المتجر موجودًا. حدّث الصفحة.',
    PartnerStoreFailure.pendingActivation => 'المتجر بانتظار تفعيل الشريك. فعّل الشريك أولًا.',
    PartnerStoreFailure.invalidName => nameRequired,
    PartnerStoreFailure.invalidLocationOrCategory =>
      'التصنيف أو المدينة أو المنطقة غير صالحة. اختر من جديد.',
    PartnerStoreFailure.invalidInstagram => 'رابط إنستغرام غير صالح. يجب أن يكون على instagram.com.',
    PartnerStoreFailure.invalidFacebook => 'رابط فيسبوك غير صالح. يجب أن يكون على facebook.com.',
    PartnerStoreFailure.invalidWebsite => 'رابط الموقع غير صالح.',
    PartnerStoreFailure.invalidHours => 'ساعات العمل غير صالحة. راجع أوقات كل يوم.',
    PartnerStoreFailure.invalidRequest => 'البيانات المدخلة غير صالحة. راجعها وحاول مجددًا.',
    PartnerStoreFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerStoreFailure.forbidden => 'ليست لديك صلاحية إدارة متاجر الشركاء.',
    PartnerStoreFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    PartnerStoreFailure.unknown => 'حدث خطأ غير متوقع. حاول مجددًا.',
  };
}
