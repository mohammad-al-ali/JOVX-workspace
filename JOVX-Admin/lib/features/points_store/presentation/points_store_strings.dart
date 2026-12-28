import '../domain/points_store.dart';

/// Arabic texts of the points store tab. Admin is Arabic-only and has no
/// localization layer, so the feature keeps its texts here.
abstract final class PointsStoreStrings {
  static const tab = 'متجر النقاط';
  static const authoritiesUnknown = 'تعذر قراءة صلاحياتك.';
  static const noAccess = 'لا تملك صلاحية في متجر النقاط.';
  static const retry = 'إعادة المحاولة';
  static const loadMore = 'عرض المزيد';
  static const noPermission = 'لا تملك صلاحية لعرض هذه القائمة.';
  static const priceRange = 'السعر من 1 إلى 1000000000 نقطة.';
  static const stockRange = 'المخزون من 0 إلى 1000000.';
  static const monthsRange = 'المدة من 1 إلى 60 شهراً.';
  static const loadFailed = 'تعذر التحميل. تحقق من الاتصال ثم أعد المحاولة.';

  // Sections.
  static const sectionProducts = 'المنتجات';
  static const sectionReservations = 'الحجوزات';
  static const sectionHandover = 'التسليم';

  // Products.
  static const addProduct = 'منتج جديد';
  static const editProduct = 'تعديل المنتج';
  static const productsEmpty = 'لا توجد منتجات بعد.';
  static const productsNoMatch = 'لا توجد منتجات مطابقة.';
  static const searchProducts = 'ابحث عن منتج';
  static const clearSearch = 'مسح البحث';
  static const filterTooltip = 'تصفية';
  static const filterProducts = 'تصفية المنتجات';
  static const filterReservations = 'تصفية الحجوزات';
  static const filterWaiting = 'بانتظار الاستلام';
  static const filterLog = 'كل العمليات (السجل)';
  static const published = 'منشور';
  static const hidden = 'مخفي';
  static const soldOut = 'نفد المخزون';
  static const publishSwitch = 'منشور للأعضاء';
  static const name = 'اسم المنتج';
  static const description = 'الوصف (اختياري)';
  static const price = 'السعر بالنقاط';
  static const stock = 'المخزون (العدد النهائي)';
  static const pickupPlace = 'مكان الاستلام';
  static const pickupMonths = 'مدة الاستلام بالأشهر';
  static const image = 'الصورة';
  static const cardProduct = 'المنتج';
  static const cardPrice = 'السعر والمخزون';
  static const cardPickup = 'الاستلام';
  static const stockShort = 'المخزون';
  static const pickImage = 'اختيار صورة';
  static const changeImage = 'تغيير الصورة';
  static const imagePending = 'صورة جديدة، تُرفع عند الحفظ.';
  static const save = 'حفظ';
  static const required = 'هذا الحقل مطلوب.';
  static const wholeNumber = 'أدخل عدداً صحيحاً.';
  static const created = 'أُضيف المنتج.';
  static const saved = 'حُفظ المنتج.';
  static const visibilitySaved = 'حُفظت حالة النشر.';
  static const savedWithoutImage =
      'حُفظ المنتج لكن تعذر رفع الصورة. افتح المنتج وأعد رفعها.';
  static const stockReloadFailed =
      'تغيّر مخزون هذا المنتج بعد فتح الشاشة، ولم يُحفظ شيء. تعذر تحميل الرقم '
      'الحالي؛ أعد فتح المنتج ثم احفظ من جديد.';
  static const stockReloaded =
      'تغيّر مخزون هذا المنتج بعد فتح الشاشة (حجز جديد أو تعديل). لم يُحفظ شيء، '
      'وأُعيد تحميل الرقم الحالي. راجعه ثم احفظ من جديد.';

  static String stockOf(int stock) => 'المخزون: $stock';
  static String priceOf(int points) => '$points نقطة';

  // Reservations and log.
  static const reservationsEmpty = 'لا توجد حجوزات بانتظار التسليم.';
  static const logEmpty = 'لا توجد عمليات مطابقة.';
  static const search = 'اسم العضو أو هاتفه';
  static const filterAll = 'الكل';
  static const statusReady = 'جاهز للتسليم';
  static const statusDelivered = 'تم التسليم';
  static const statusExpired = 'منتهي';
  static const statusCancelled = 'ملغى';
  static const cancelReservation = 'إلغاء الحجز';
  static const cancelTitle = 'إلغاء الحجز';
  static const cancelHint =
      'سيقرأ العضو هذا السبب. تعود النقاط والقطعة إلى المخزون تلقائياً.';
  static const reasonLabel = 'سبب الإلغاء';
  static const confirmCancel = 'تأكيد الإلغاء';
  static const back = 'رجوع';
  static const cancelled = 'أُلغي الحجز.';
  static const unknownMember = 'حساب محذوف';

  static String statusOf(ReservationStatus status) => switch (status) {
    ReservationStatus.ready => statusReady,
    ReservationStatus.delivered => statusDelivered,
    ReservationStatus.expired => statusExpired,
    ReservationStatus.cancelled => statusCancelled,
    ReservationStatus.unknown => '—',
  };

  static String lastDayOf(String day) => 'آخر يوم للاستلام: ${dayText(day)}';
  static String reservedAtOf(String when) => 'تاريخ الحجز: $when';
  static String deliveredOf(String when, String? by) =>
      by == null || by.isEmpty ? 'سُلّم: $when' : 'سُلّم: $when · $by';
  static String expiredOf(String when) => 'انتهى: $when';
  static String cancelledOf(String when, String? by) =>
      by == null || by.isEmpty ? 'أُلغي: $when' : 'أُلغي: $when · $by';
  static String reasonOf(String reason) => 'السبب: $reason';

  /// `2026-12-20` as `20/12/2026`.
  static String dayText(String day) {
    final parts = day.split('-');
    if (parts.length != 3) return day;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  // Hand-over.
  static const scanHint =
      'امسح رمز العضو من التطبيق أو باركود بطاقته المطبوعة، ثم أكّد تسليم '
      'كل حجز تسلّمه.';
  static const scanButton = 'مسح رمز العضو';
  static const scanAgain = 'مسح عضو آخر';
  static const noReady = 'لا توجد حجوزات جاهزة لهذا العضو.';
  static const deliver = 'تأكيد التسليم';
  static const delivered = 'تم التسليم';
  static const deliverTitle = 'تأكيد التسليم';
  static const deliveredDone = 'سُجّل التسليم.';
  static String deliverBody(String product) =>
      'هل سلّمت «$product» للعضو؟ لا يمكن التراجع عن التأكيد.';
  static String scanValidUntil(String time) => 'الرمز صالح حتى $time';
  static String cardOf(String masked) => 'البطاقة: $masked';
  static String numberOf(String number) => 'رقم العضو: $number';

  static String failure(PointsStoreFailure reason) => switch (reason) {
    PointsStoreFailure.stockChanged => stockReloaded,
    PointsStoreFailure.productNotFound =>
      'لم يعد هذا المنتج موجوداً. حدّث القائمة.',
    PointsStoreFailure.invalidName => 'الاسم سطر واحد من 1 إلى 120 حرفاً.',
    PointsStoreFailure.invalidDescription => 'الوصف أطول من المسموح.',
    PointsStoreFailure.invalidPrice => 'السعر عدد صحيح موجب بالنقاط.',
    PointsStoreFailure.invalidStock => 'المخزون عدد صحيح من 0 إلى 1000000.',
    PointsStoreFailure.invalidPickupPlace =>
      'مكان الاستلام سطر واحد من 1 إلى 300 حرف.',
    PointsStoreFailure.invalidPickupMonths =>
      'مدة الاستلام من 1 إلى 60 شهراً.',
    PointsStoreFailure.imageTooLarge => 'الصورة أكبر من 2 ميغابايت.',
    PointsStoreFailure.imageType => 'اختر صورة JPEG أو PNG.',
    PointsStoreFailure.imageBusy => 'رفع آخر يجري الآن. أعد المحاولة بعد قليل.',
    PointsStoreFailure.imageStorage => 'تعذر حفظ الصورة على الخادم الآن.',
    PointsStoreFailure.invalidCancelReason =>
      'اكتب سبب الإلغاء (حتى 300 حرف).',
    PointsStoreFailure.reservationNotFound =>
      'لم يعد هذا الحجز موجوداً. حدّث القائمة.',
    PointsStoreFailure.alreadyDelivered => 'هذا الحجز سُلّم من قبل.',
    PointsStoreFailure.reservationExpired => 'انتهت مدة هذا الحجز.',
    PointsStoreFailure.reservationCancelled => 'هذا الحجز ملغى.',
    PointsStoreFailure.deadlinePassed =>
      'انتهى آخر يوم للاستلام؛ الحجز منتهٍ ولا تعود نقاطه.',
    PointsStoreFailure.familyCodeNotAllowed =>
      'رمز أحد أفراد العائلة لا يصلح للتسليم. اطلب رمز صاحب البطاقة نفسه.',
    PointsStoreFailure.scanInvalid =>
      'الرمز غير صالح أو منتهٍ أو استُخدم من قبل. اطلب رمزاً جديداً.',
    PointsStoreFailure.scanNotFound => 'لم يعد المسح معروفاً. امسح الرمز من جديد.',
    PointsStoreFailure.scanExpired =>
      'انتهت صلاحية المسح (5 دقائق). امسح الرمز من جديد.',
    PointsStoreFailure.membershipExpired => 'انتهت عضوية هذا الحساب.',
    PointsStoreFailure.cardNotActive => 'بطاقة هذا العضو غير فعالة.',
    PointsStoreFailure.invalidQuery => 'تعذر تطبيق البحث. عدّله وأعد المحاولة.',
    PointsStoreFailure.invalidRequest =>
      'راجع الحقول: إحداها خارج الحدود المسموحة.',
    PointsStoreFailure.ignored => '',
    PointsStoreFailure.forbidden => 'لا تملك صلاحية لهذا الإجراء.',
    PointsStoreFailure.network => 'تحقق من الاتصال ثم أعد المحاولة.',
    PointsStoreFailure.unknown => 'تعذر إتمام العملية. أعد المحاولة.',
  };
}
