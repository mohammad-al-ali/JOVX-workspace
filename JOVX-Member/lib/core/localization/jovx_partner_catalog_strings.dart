/// Texts of the partner's products tab and product form (Arabic, RTL).
abstract final class JovxPartnerCatalogStrings {
  static const title = 'منتجاتي';
  static const add = 'منتج جديد';
  static const empty = 'لا توجد منتجات بعد.';
  static const emptyHint = 'أضف أول منتج، وتراجعه الإدارة قبل ظهوره للأعضاء.';
  static const noStore = 'لا يوجد متجر مرتبط بحسابك بعد. تواصل مع الإدارة.';
  static const loadFailed = 'تعذر تحميل المنتجات.';
  static String count(int n) => 'المنتجات ($n)';

  static const currency = 'ل.س';
  static String memberPrice(String v) => 'للعضو $v';
  static String points(String v) => '$v نقطة';
  static String stock(int n) => 'المخزون $n';
  static const outOfStock = 'نفد';
  static String reason(String text) => 'سبب الإدارة: $text';

  static const review = <String, String>{
    'pending': 'قيد المراجعة',
    'approved': 'معتمد',
    'rejected': 'مرفوض',
    'hidden': 'أخفته الإدارة',
  };
  static const shown = 'ظاهر للأعضاء';
  static const outOfStockState = 'نفد من المخزون';
  static const unlimitedStock = 'مخزون غير محدود';

  // Filters of the list
  static const filterAll = 'الكل';
  static const filterShown = 'ظاهرة';
  static const filterPending = 'قيد المراجعة';
  static const filterNotShown = 'غير ظاهرة';
  static const emptyFilter = 'لا توجد منتجات في هذا التصنيف.';
  static const hiddenByYou = 'مخفي منك';

  // Actions
  static const edit = 'تعديل';
  static const editStock = 'المخزون';
  static const hide = 'إخفاء عن الأعضاء';
  static const show = 'إظهار للأعضاء';
  static const delete = 'حذف';
  static const nowHidden = 'أُخفي المنتج عن الأعضاء.';
  static const nowShown = 'أصبح المنتج ظاهراً.';
  static const stockTitle = 'المخزون';
  static const stockHelp = 'تعديل المخزون لا يعيد المنتج للمراجعة.';
  static const stockSaved = 'حُفظ المخزون.';
  static const stockInvalid = 'من 0 إلى 1,000,000';
  static const deleteTitle = 'حذف المنتج';
  static String deleteBody(String name) => 'سيختفي «$name» من متجرك فوراً. لا يمكن التراجع.';
  static const deleted = 'حُذف المنتج.';
  static const cancel = 'إلغاء';
  static const save = 'حفظ';

  // Form
  static const newTitle = 'منتج جديد';
  static const editTitle = 'تعديل المنتج';
  static const reviewNote = 'أي تعديل هنا يعيد المنتج للمراجعة ويخفيه عن الأعضاء حتى موافقة الإدارة.';
  static const name = 'اسم المنتج';
  static const category = 'التصنيف';
  static const description = 'الوصف (اختياري)';
  static const price = 'السعر (ل.س)';
  static const autoNote = 'سعر العضو والنقاط يحسبهما JOVX من السعر حسب نسبتك المتفق عليها.';
  static const customMemberPrice = 'سعر عضو أقل (اختياري)';
  static const customMemberPriceHelp = 'اتركه فارغاً ليُحسب سعر العضو تلقائياً من خصمك.';
  static const pointsLabel = 'نقاط العضو';
  static const pointsHelpWaiting = 'تُحسب النقاط تلقائياً بعد إدخال السعر.';
  static String pointsHelp(String minimum) => 'تُحسب تلقائياً (الحد الأدنى $minimum). يمكنك رفعها فقط، لا خفضها.';
  static String pointsEarned(String points) =>
      'برتبة متجرك الحالية يكسب العضو $points نقطة عن كل قطعة، وتُخصم من محفظتك عند البيع.';
  static const pointsRequired = 'النقاط مطلوبة.';
  static String pointsBelowMinimum(String minimum) => 'لا يمكن أن تقل النقاط عن الحد الأدنى ($minimum).';
  static String currentMemberPrice(String v) => 'سعر العضو الحالي: $v ل.س';
  static const trackStock = 'تتبع المخزون';
  static const trackStockHelp = 'ينقص عند البيع، ويظهر «نفد» عند الصفر.';
  static const quantity = 'الكمية';
  static const submit = 'حفظ وإرسال للمراجعة';
  static const saving = 'جارٍ الحفظ...';
  static const required = 'هذا الحقل مطلوب.';
  static const priceInvalid = 'أدخل سعراً صحيحاً.';
  static const savedForReview = 'حُفظ المنتج، ويظهر للأعضاء بعد موافقة الإدارة.';
  static const saved = 'حُفظ المنتج.';
  static const resubmitUnchanged = 'لم تغيّر شيئاً. عدّل المنتج حسب سبب الرفض ثم أرسله.';
  static const resubmitStockOnly = 'حُفظ المخزون، لكن المنتج ما زال مرفوضاً. عدّله حسب سبب الرفض ثم أرسله.';

  // Images
  static String imagesTitle(int n, int max) => 'صور المنتج ($n/$max)';
  static const imagesHelp = 'الأولى هي الغلاف. أي صورة جديدة تعيد المنتج للمراجعة.';
  static const imagesAfterSave = 'احفظ المنتج أولاً، ثم أضف صوره.';
  static const addImage = 'صورة';
  static const imageAdded = 'أُضيفت الصورة، وعاد المنتج للمراجعة.';
  static const imageRemoved = 'حُذفت الصورة، وعاد المنتج للمراجعة.';
  static const imagePickFailed = 'تعذر اختيار الصورة.';
  static const imageNotOnWeb = 'إضافة الصور متاحة من تطبيق الهاتف.';

  static const errors = <String, String>{
    'MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT': 'سعر العضو أعلى من المسموح. يجب أن يمنح خصمك الأدنى على الأقل.',
    'POINTS_BELOW_MINIMUM': 'النقاط أقل من الحد الأدنى لهذا السعر.',
    'INVALID_PRICE': 'السعر غير صحيح.',
    'INVALID_PRODUCT_NAME': 'اسم المنتج غير صالح.',
    'INVALID_STOCK': 'الكمية غير صحيحة.',
    'STOCK_NOT_TRACKED': 'هذا المنتج لا يتتبع المخزون.',
    'CATEGORY_NOT_FOUND': 'التصنيف غير متاح. اختر تصنيفاً آخر.',
    'PRODUCT_CHANGED_RELOAD': 'تغيّر المنتج منذ فتحه. أغلق النموذج وافتحه من جديد.',
    'PRODUCT_NOT_FOUND': 'لم يُعثر على المنتج.',
    'STORE_NOT_FOUND': 'لم يُعثر على المتجر.',
    'REQUEST_ID_REUSED': 'تعذر تسجيل المنتج. أعد فتح النموذج وحاول من جديد.',
    'TOO_MANY_IMAGES': 'بلغ المنتج الحد الأقصى من الصور.',
    'IMAGE_TOO_LARGE': 'الصورة أكبر من 2 ميغابايت.',
    'IMAGE_TYPE_NOT_ALLOWED': 'نوع الصورة غير مسموح. استخدم JPEG أو PNG.',
    'IMAGE_UNREADABLE': 'تعذر قراءة الصورة. اختر صورة أخرى.',
    'IMAGE_UPLOAD_IN_PROGRESS': 'هناك صورة تُرفع الآن. انتظر قليلاً.',
    'IMAGE_PROCESSING_BUSY': 'الخادم مشغول بمعالجة الصور. حاول بعد قليل.',
    'IMAGE_STORAGE_NOT_CONFIGURED': 'رفع الصور غير متاح حالياً.',
    'IMAGE_NOT_FOUND': 'لم يُعثر على الصورة.',
    'INVALID_REQUEST': 'بعض البيانات غير صحيحة. راجع الحقول ثم أعد المحاولة.',
    'FORBIDDEN': 'لا تملك صلاحية تعديل المنتجات.',
    'AUTH_REQUIRED': 'انتهت الجلسة. سجّل الدخول من جديد.',
    'NETWORK_ERROR': 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.',
  };
  static const unknownError = 'تعذر إتمام العملية الآن. حاول مرة أخرى.';

  // Preview of the product as the customer sees it.
  static const previewTitle = 'معاينة للزبون';
  static const previewHelp = 'هكذا سيظهر منتجك في المتجر بعد موافقة الإدارة.';
  static const previewNamePlaceholder = 'اسم المنتج';
  static const previewPending = 'يظهر للزبائن بعد أن توافق الإدارة على المنتج.';
  static const previewHiddenNoStock = 'الكمية صفر: المنتج لا يظهر للزبائن حتى تضيف كمية.';
  static const previewHiddenUnpublished = 'المنتج مخفي عن الزبائن (أوقفت إظهاره).';
  static const previewVisible = 'المنتج ظاهر للزبائن.';
  static const previewQuoteFailed = 'تعذّر حساب سعر العضو للمعاينة الآن؛ يُحسب عند الحفظ.';
  static const previewMemberPriceHint = 'سعر العضو الظاهر هنا يحسبه JOVX.';
}
