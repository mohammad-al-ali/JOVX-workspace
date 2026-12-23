import '../domain/partner_logo_review.dart';

/// Arabic texts of the logo review (Admin is Arabic-only).
abstract final class LogoReviewStrings {
  static const entry = 'مراجعة شعارات المتاجر';
  static const title = 'مراجعة الشعارات';
  static const empty = 'لا توجد شعارات بانتظار المراجعة.';
  static const retry = 'إعادة المحاولة';
  static const newLogo = 'الشعار الجديد';
  static const currentLogo = 'الشعار الحالي';
  static const noCurrentLogo = 'لا يوجد شعار حالياً';
  static const approve = 'موافقة';
  static const reject = 'رفض';
  static const approved = 'تمت الموافقة على الشعار.';
  static const rejected = 'تم رفض الشعار وإبلاغ الشريك.';
  static const rejectTitle = 'رفض الشعار';
  static const reasonLabel = 'سبب الرفض (يصل إلى الشريك)';
  static const reasonRequired = 'اكتب سبب الرفض.';
  static const cancel = 'إلغاء';
  static const confirmReject = 'رفض';
  static const imageFailed = 'تعذر عرض الصورة';
  static String owner(String name) => 'المالك: $name';

  static String loadFailure(LogoReviewFailure reason) => switch (reason) {
    LogoReviewFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    LogoReviewFailure.forbidden => 'ليست لديك صلاحية مراجعة الشعارات.',
    LogoReviewFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    _ => 'تعذر تحميل الشعارات. حاول مجددًا.',
  };

  static String decideFailure(LogoReviewFailure reason) => switch (reason) {
    LogoReviewFailure.notPending => 'لم يعد هذا الشعار بانتظار المراجعة. حُدّثت القائمة.',
    LogoReviewFailure.notFound => 'لم يعد المتجر موجودًا. حُدّثت القائمة.',
    LogoReviewFailure.invalidReason => 'سبب الرفض غير صالح (حتى $logoRejectionReasonMax حرفًا).',
    LogoReviewFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    LogoReviewFailure.forbidden => 'ليست لديك صلاحية مراجعة الشعارات.',
    LogoReviewFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    LogoReviewFailure.unknown => 'تعذر تنفيذ القرار. حاول مجددًا.',
  };
}
