/// Texts of the partner's «متجري» screens (Arabic, RTL).
abstract final class JovxPartnerStoreStrings {
  static const title = 'متجري';
  static const accountEntry = 'متجري';
  static const accountEntrySubtitle = 'بيانات المتجر ومواعيد العمل';
  static const empty = 'لا يوجد متجر مرتبط بحسابك بعد. تواصل مع الإدارة.';
  static const loadFailed = 'تعذر تحميل بيانات المتجر.';

  static const statuses = <String, String>{
    'ACTIVE': 'نشط',
    'PENDING': 'بانتظار تفعيل الإدارة',
    'SUSPENDED': 'موقوف',
  };

  // Details card
  static const detailsTitle = 'بيانات المتجر';
  static const edit = 'تعديل';
  static const category = 'التصنيف';
  static const location = 'العنوان';
  static const phone = 'هاتف التواصل';
  static const map = 'الموقع على الخريطة';
  static const mapSet = 'محدد';
  static const mapUnset = 'غير محدد';
  static const description = 'الوصف';
  static const none = 'غير محدد';

  // Hours card
  static const hoursTitle = 'مواعيد العمل';
  static const hoursUnset = 'لم تُحدد مواعيد العمل بعد.';
  static const closed = 'مغلق';
  static const hoursNote =
      'بتوقيت دمشق. إذا كان الإغلاق قبل الفتح فالمتجر يغلق بعد منتصف الليل (مثل 18:00 إلى 02:00).';
  static const opens = 'يفتح';
  static const closes = 'يغلق';
  static const saveHours = 'حفظ المواعيد';
  static const hoursSaved = 'حُفظت مواعيد العمل.';
  static String sameTimes(String day) => 'وقت الإغلاق يجب أن يختلف عن وقت الفتح ($day).';

  static const days = <int, String>{
    1: 'الإثنين',
    2: 'الثلاثاء',
    3: 'الأربعاء',
    4: 'الخميس',
    5: 'الجمعة',
    6: 'السبت',
    7: 'الأحد',
  };

  // Edit form
  static const editTitle = 'تعديل المتجر';
  static const name = 'اسم المتجر';
  static const city = 'المدينة';
  static const address = 'الحي';
  static const chooseCityFirst = 'اختر المدينة أولاً';
  static const street = 'الشارع والبناء (اختياري)';
  static const contactPhone = 'هاتف التواصل العام (اختياري)';
  static const contactPhoneHelp = 'مستقل عن هاتف الدخول. اتركه فارغاً لإزالته.';
  static const descriptionField = 'وصف المتجر (اختياري)';
  static const useMyLocation = 'استخدم موقعي الحالي';
  static const locating = 'جارٍ تحديد الموقع...';
  static const locationHelp = 'قف داخل متجرك ثم اضغط الزر ليظهر المتجر للأعضاء في مكانه الصحيح.';
  static const locationTaken = 'حُدد موقع المتجر. اضغط «حفظ» لتثبيته.';
  static const clearLocation = 'إزالة الموقع';
  static const locationFailed = 'تعذر تحديد الموقع. حاول مرة أخرى.';
  static const cancel = 'إلغاء';
  static const save = 'حفظ';
  static const saving = 'جارٍ الحفظ...';
  static const saved = 'حُفظت بيانات المتجر.';
  static const required = 'هذا الحقل مطلوب.';

  static const errors = <String, String>{
    'STORE_NOT_FOUND': 'لم يُعثر على المتجر.',
    'INVALID_STORE_HOURS': 'مواعيد العمل غير صحيحة. راجع الأيام ثم أعد المحاولة.',
    'INVALID_PHONE_NUMBER': 'رقم الهاتف غير صالح.',
    'INVALID_REQUEST': 'بعض البيانات غير صحيحة. راجع الحقول ثم أعد المحاولة.',
    'PARTNER_NOT_FOUND': 'حساب الشريك غير موجود.',
    'FORBIDDEN': 'تعديل المتجر متاح لمالك الحساب فقط.',
    'AUTH_REQUIRED': 'انتهت الجلسة. سجّل الدخول من جديد.',
    'NETWORK_ERROR': 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.',
  };
  static const unknownError = 'تعذر الحفظ الآن. حاول مرة أخرى.';

  /// «متجري» tab: the store as customers see it.
  static const storefrontNoStore = 'لا يوجد متجر مرتبط بحسابك بعد.';
  static const storefrontFailed = 'تعذّر عرض متجرك الآن. تحقق من الاتصال وحاول مرة أخرى.';

  // «متجري» hub: manage the store, or see it as customers do.
  static const hubNotPublic = 'متجرك غير ظاهر للزبائن الآن في دليل الشركاء.';
  static const hubManage = 'إدارة المتجر';
  static const hubCustomerView = 'صفحة متجري';
  static const hubPreviewAsMember = 'معاينة كما يراه العضو';
  static const hubCardTitle = 'بطاقة متجرك للزبائن';
  static const hubCardHelp = 'هكذا تظهر بطاقتك في صفحة الشركاء. اضغط عليها لترى صفحة متجرك.';
  static const sectionBasics = 'معلومات المتجر';
  static const sectionContact = 'العنوان والتواصل';
  static const sectionMap = 'الموقع على الخريطة';
  static const sectionHours = 'ساعات العمل';
  static const mapHelpSet = 'يظهر متجرك على الخريطة ويستخدمه الزبائن للوصول إليك.';
  static const mapHelpUnset = 'حدّد موقعك ليجدك الزبائن على الخريطة.';
  static const mapEdit = 'تحديد الموقع';
}
