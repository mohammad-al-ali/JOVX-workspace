import '../domain/partner_ratings.dart';

/// Arabic texts of partner ratings moderation. Admin is Arabic-only and has no localization layer,
/// so the feature keeps its texts here instead of inline in widgets.
final class PartnerRatingsStrings {
  const PartnerRatingsStrings();

  // Entries on the partners screen.
  String get entryRatings => 'تقييمات الشركاء';
  String get entryReasons => 'أسباب التقييم';
  String get entryPartnerRatings => 'تقييمات هذا الشريك';

  // The button on each partner row of the tier list.
  String get entryRowRatings => 'التقييمات';

  // Moderation list.
  String get unknownPartner => 'شريك غير معروف';
  String get unknownMember => 'عضو غير معروف';
  String get moderationTitle => 'تقييمات الشركاء';
  String moderationTitleFor(String partnerName) => 'تقييمات $partnerName';
  String get filterTitle => 'تصفية التقييمات';
  String get filterAll => 'الكل';
  String get filterVisible => 'ظاهرة';
  String get filterHidden => 'مخفية';
  String get statusVisible => 'ظاهر';
  String get statusHidden => 'مخفي';
  String get emptyRatings => 'لا توجد تقييمات.';
  String get loadMore => 'تحميل المزيد';
  String get retry => 'إعادة المحاولة';
  String starsLabel(int stars) => '$stars من 5';
  String memberLine(String memberName) => 'العضو: $memberName';
  String reasonLine(String label) => 'السبب: $label';
  String hiddenReasonLine(String reason) => 'سبب الإخفاء: $reason';

  // Hide and restore.
  String get hide => 'إخفاء';
  String get restore => 'إظهار';
  String get cancel => 'إلغاء';
  String get hideTitle => 'إخفاء التقييم';
  String hideBody(String memberName, String partnerName) =>
      'سيختفي تقييم $memberName للشريك $partnerName من تطبيق الأعضاء، مع الاحتفاظ به في السجل.';
  String get hideReasonLabel => 'سبب الإخفاء';
  String get hideReasonRequired => 'اكتب سبب الإخفاء.';
  String get hideDone => 'تم إخفاء التقييم.';
  String get restoreTitle => 'إظهار التقييم؟';
  String restoreBody(String memberName, String partnerName) =>
      'سيعود تقييم $memberName للشريك $partnerName للظهور في تطبيق الأعضاء.';
  String get restoreDone => 'تم إظهار التقييم.';

  // Reasons.
  String get reasonsTitle => 'أسباب التقييم';
  String get reasonsHint => 'يختار العضو أحد الأسباب المفعّلة عند تقييم ثلاث نجوم أو أقل.';
  String get emptyReasons => 'لا توجد أسباب بعد.';
  String get addReason => 'إضافة سبب';
  String get editReason => 'تعديل السبب';
  String get reasonLabel => 'نص السبب';
  String get reasonLabelRequired => 'اكتب نص السبب.';
  String get save => 'حفظ';
  String get reasonActive => 'مفعّل';
  String get reasonInactive => 'موقوف';
  String get moveUp => 'تحريك للأعلى';
  String get moveDown => 'تحريك للأسفل';
  String get reasonAdded => 'تمت إضافة السبب.';
  String get reasonExists => 'هذا السبب موجود من قبل.';
  String get reasonExistsInactive => 'هذا السبب موجود من قبل لكنه موقوف. فعّله من القائمة.';
  String get reasonSaved => 'تم حفظ السبب.';
  String get reasonActivated => 'تم تفعيل السبب.';
  String get reasonDeactivated => 'تم إيقاف السبب.';

  /// The one place a failure becomes a message.
  String failure(PartnerRatingsFailureKind kind) => switch (kind) {
        PartnerRatingsFailureKind.network => 'تعذر الاتصال بالخادم. تحقق من الإنترنت وحاول مجدداً.',
        PartnerRatingsFailureKind.unauthenticated => 'انتهت الجلسة. سجّل الدخول من جديد.',
        PartnerRatingsFailureKind.forbidden => 'ليست لديك صلاحية لهذه العملية.',
        PartnerRatingsFailureKind.ratingNotFound => 'التقييم غير موجود. حدّث القائمة.',
        PartnerRatingsFailureKind.reasonRequired => hideReasonRequired,
        PartnerRatingsFailureKind.unknownReason => 'السبب غير موجود. حدّث القائمة.',
        PartnerRatingsFailureKind.reasonNotFound => 'السبب غير موجود. حدّث القائمة.',
        PartnerRatingsFailureKind.reasonLabelTaken => 'يوجد سبب آخر بهذا النص. اختر نصاً مختلفاً.',
        PartnerRatingsFailureKind.invalid => 'البيانات المدخلة غير صالحة. راجعها وحاول مجدداً.',
        PartnerRatingsFailureKind.conflict => 'تغيّرت البيانات في هذه الأثناء. حدّث القائمة وحاول مجدداً.',
        PartnerRatingsFailureKind.reasonsChanged => 'تغيّرت قائمة الأسباب وتم تحديثها. حاول مجدداً.',
        PartnerRatingsFailureKind.unknown => 'تعذر إتمام العملية. حدّث القائمة للتحقق.',
      };
}
