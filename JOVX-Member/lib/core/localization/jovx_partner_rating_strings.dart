/// Texts of the partner ratings section, badge and rating form (Arabic, RTL).
abstract final class JovxPartnerRatingStrings {
  static const sectionTitle = 'تقييمات الأعضاء';

  static String ratingsCount(int count) => switch (count) {
        1 => 'تقييم واحد',
        2 => 'تقييمان',
        <= 10 => '$count تقييمات',
        _ => '$count تقييماً',
      };

  /// Read aloud for a row of stars.
  static String starsOutOfFive(String value) => '$value من 5 نجوم';

  /// Read aloud for one star of the picker.
  static String pickStars(int stars) => switch (stars) {
        1 => 'نجمة واحدة',
        2 => 'نجمتان',
        _ => '$stars نجوم',
      };

  static String badgeLabel(String average, int count) => 'التقييم $average من 5، ${ratingsCount(count)}';

  static const emptyTitle = 'لا توجد تقييمات بعد';
  static const emptySubtitle = 'كن أول من يقيّم هذا الشريك.';
  static const emptyOwnerSubtitle = 'سيظهر هنا ما يكتبه الأعضاء عن متجرك.';

  static const loadFailed = 'تعذر تحميل التقييمات.';
  static const unavailable = 'تقييمات هذا الشريك غير متاحة حالياً.';
  static const retry = 'إعادة المحاولة';
  static const loadMore = 'عرض المزيد';
  static const loadMoreFailed = 'تعذر تحميل المزيد. حاول مرة أخرى.';

  static const rate = 'قيّم هذا الشريك';
  static const editRating = 'تعديل تقييمك';
  static const hiddenByAdministration = 'تقييمك مخفي من قبل الإدارة ولا يظهر للآخرين.';

  static const formTitleNew = 'قيّم هذا الشريك';
  static const formTitleEdit = 'تعديل تقييمك';
  static const pickStarsHint = 'اختر عدد النجوم';
  static const reasonTitle = 'ما سبب تقييمك؟';
  static const reasonTitleOptional = 'سبب تقييمك (اختياري)';
  static const reasonsLoadFailed = 'تعذر تحميل قائمة الأسباب.';
  static const noReasonsAvailable = 'لا توجد أسباب متاحة حالياً، لذلك لا يمكن إرسال تقييم من ثلاث نجوم أو أقل.';
  static const submit = 'إرسال التقييم';
  static const saveEdit = 'حفظ التعديل';
  static const saved = 'تم حفظ تقييمك.';

  static const errorInvalidStars = 'اختر من نجمة إلى خمس نجوم.';
  static const errorReasonRequired = 'اختر سبباً لتقييمك.';
  static const errorUnknownReason = 'السبب المختار لم يعد متاحاً. اختر سبباً آخر.';
  static const errorPartnerNotFound = 'هذا الشريك غير موجود.';
  static const errorPartnerNotActive = 'هذا الشريك غير متاح للتقييم حالياً.';
  static const errorRatingNotFound = 'لم نجد تقييمك. حاول مرة أخرى.';
  static const errorAuthRequired = 'سجّل الدخول لتتمكن من التقييم.';
  static const errorForbidden = 'لا يمكن التقييم من هذا الحساب.';
  static const errorNetwork = 'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';
  static const errorRateLimited = 'محاولات كثيرة جداً. حاول لاحقاً.';
  static const errorGeneric = 'تعذر حفظ تقييمك. حاول مرة أخرى.';

  // The partner's own ratings card ("my ratings").
  static const ownTitle = 'تقييماتي';
  static const ownEmptyTitle = 'لا توجد تقييمات بعد';
  static const ownEmptySubtitle = 'ستظهر هنا تقييمات الأعضاء لمتجرك.';
  static const ownLoadFailed = 'تعذر تحميل تقييماتك.';
  static const ownSignedOut = 'انتهت الجلسة. سجّل الدخول مرة أخرى.';
  static const ownForbidden = 'ليست لديك صلاحية عرض التقييمات.';
  static const ownPartnerNotFound = 'لم نجد حساب الشريك.';
}
