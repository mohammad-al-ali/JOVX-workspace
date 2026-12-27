import '../utils/jovx_currency.dart';

/// Words of the points store («متجر النقاط») and «حجوزاتي» (Arabic, RTL).
///
/// Rules and refusals are stated by the server; the lines here only phrase what
/// the server decided.
abstract final class JovxPointsStoreStrings {
  static const title = 'متجر النقاط';
  static const myReservations = 'حجوزاتي';

  /// The points page: the balance, with the ways into the store and «حجوزاتي».
  static const pointsPageTitle = 'النقاط';
  static const pointsPageHeadline = 'حوّل نقاطك إلى مكافآت';

  // Entry card on the points page.
  static const entrySubtitle = 'احجز مكافآتك بنقاطك';
  static const myReservationsSubtitle = 'مكافآتك المحجوزة وآخر يوم للاستلام';

  // Balance.
  static const balanceLabel = 'رصيد نقاطك';
  static String points(int n) => '${JovxCurrency.formatNumber(n)} نقطة';

  // What a visitor and a family member are told: they see the products only.
  static const familyViewerNote = 'الحجز لصاحب البطاقة فقط. يمكنك تصفح المكافآت.';
  static const visitorViewerNote =
      'الحجز لأصحاب بطاقة JOVX. يمكنك تصفح المكافآت.';

  // A product.
  static const reserve = 'احجز';
  static const enoughPoints = 'نقاطك تكفي';
  static String remaining(int n) => 'باقي ${points(n)}';
  static const reserving = 'جارٍ الحجز…';
  static const pickupPlace = 'مكان الاستلام';
  static String pickupMonths(int m) => switch (m) {
    1 => 'مهلة الاستلام: شهر واحد',
    2 => 'مهلة الاستلام: شهران',
    <= 10 => 'مهلة الاستلام: $m أشهر',
    _ => 'مهلة الاستلام: $m شهرًا',
  };

  // Confirmation before the points are spent.
  static const confirmTitle = 'تأكيد الحجز';
  static String confirmBody(String name, int price, String place) =>
      'ستُخصم $price نقطة من رصيدك لحجز «$name».\n'
      'تستلمه من: $place';
  /// Its own line in the confirmation: what happens to the points if the piece is not collected.
  static const confirmNoRefund = 'إن لم تستلمه قبل آخر يوم، لا تعود النقاط.';
  static const confirmAction = 'احجز الآن';
  static const confirmCancel = 'رجوع';

  // After a reservation.
  static const reservedTitle = 'تم الحجز';
  static String reservedBody(String name) => 'حجزت «$name».';
  static const lastDay = 'آخر يوم للاستلام';
  static const pointsPaid = 'النقاط المدفوعة';
  static const okay = 'حسناً';

  // Pickup, stated where the reservation is shown.
  static const pickupNote =
      'يستلم الحجز صاحب البطاقة فقط، بكود التطبيق المتجدد أو بالبطاقة المطبوعة.';

  // Reservation states.
  static const statusReady = 'جاهز للاستلام';
  static const statusDelivered = 'تم التسليم';
  static const statusExpired = 'انتهت المهلة';
  static const statusCancelled = 'ملغى';
  static const statusUnknown = 'حالة غير معروفة';
  static String cancelReason(String reason) => 'سبب الإلغاء: $reason';
  static String deliveredOn(String date) => 'سُلّم في $date';
  static String expiredOn(String date) => 'انتهت المهلة في $date';
  static String cancelledOn(String date) => 'أُلغي في $date';
  static String reservedOn(String date) => 'حُجز في $date';

  // Lists.
  static const emptyTitle = 'لا توجد مكافآت متاحة الآن';
  static const emptyBody = 'ستظهر هنا المكافآت عند توفرها.';
  static const reservationsEmptyTitle = 'لا توجد حجوزات بعد';
  static const reservationsEmptyBody = 'احجز مكافأة من متجر النقاط وستظهر هنا.';
  static const loadFailedTitle = 'تعذر تحميل متجر النقاط';
  static const reservationsLoadFailedTitle = 'تعذر تحميل حجوزاتك';
  static const retry = 'إعادة المحاولة';
  static const loadMore = 'عرض المزيد';
  static const moreFailed = 'تعذر تحميل المزيد · إعادة المحاولة';
  static const browseStore = 'تصفح متجر النقاط';

  /// The Arabic text for a failure code of a list request.
  static String loadError(String code) => switch (code) {
    'AUTH_REQUIRED' || 'INVALID_SESSION' => 'انتهت جلسة الدخول.',
    'NETWORK_ERROR' => 'تعذر الاتصال بالسيرفر.',
    'NETWORK_TIMEOUT' => 'الاتصال بطيء. حاول مرة أخرى.',
    _ => 'تحقق من الاتصال ثم أعد المحاولة.',
  };

  /// The Arabic text for the server's refusal of a reservation.
  static String reserveError(String code) => switch (code) {
    'REWARD_FAMILY_NOT_ALLOWED' || 'FORBIDDEN' => 'الحجز لصاحب البطاقة فقط.',
    'REWARD_PRODUCT_NOT_FOUND' => 'هذه المكافأة لم تعد متاحة.',
    'REWARD_OUT_OF_STOCK' => 'نفدت كمية هذه المكافأة.',
    'INSUFFICIENT_POINTS' => 'رصيد نقاطك لا يكفي لهذه المكافأة.',
    'MEMBERSHIP_EXPIRED' => 'انتهت عضويتك. جدّد العضوية لتتمكن من الحجز.',
    'CARD_NOT_ACTIVE' => 'بطاقتك موقوفة. لا يمكن الحجز الآن.',
    'REQUEST_ID_REUSED' => 'تعذر إكمال الحجز. حاول مرة أخرى.',
    'AUTH_REQUIRED' || 'INVALID_SESSION' => 'انتهت جلسة الدخول.',
    'NETWORK_ERROR' => 'تعذر الاتصال بالسيرفر. تأكد من حجزك في «حجوزاتي».',
    'NETWORK_TIMEOUT' => 'الاتصال بطيء. تأكد من حجزك في «حجوزاتي».',
    'RATE_LIMITED' => 'محاولات كثيرة. حاول لاحقاً.',
    _ => 'تعذر إكمال الحجز. حاول مرة أخرى.',
  };
}
