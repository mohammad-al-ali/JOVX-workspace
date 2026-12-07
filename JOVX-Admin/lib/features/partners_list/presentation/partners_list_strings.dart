import '../../partner_registration/domain/partner_registration.dart';
import '../domain/partners_list.dart';

/// Arabic texts of the partners list (Admin has no localization layer).
final class PartnersListStrings {
  const PartnersListStrings();

  String get activate => 'تفعيل';
  String get activated => 'تم تفعيل الشريك.';
  String get empty => 'لا توجد نتائج مطابقة';
  String get retry => 'إعادة المحاولة';
  String get noCategory => 'بدون تصنيف';
  String get tierHint => 'الرتبة تُضبط من تبويب "رتب الشركاء".';

  String status(PartnerStatus status) => switch (status) {
    PartnerStatus.pending => 'بانتظار التفعيل',
    PartnerStatus.active => 'نشط',
    PartnerStatus.suspended => 'معلّق',
    PartnerStatus.terminated => 'منتهي',
    PartnerStatus.unknown => 'غير معروف',
  };

  String loadFailure(PartnersListFailure reason) => switch (reason) {
    PartnersListFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnersListFailure.forbidden => 'ليست لديك صلاحية عرض الشركاء.',
    PartnersListFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    PartnersListFailure.unknown => 'تعذر تحميل الشركاء. حاول مجددًا.',
  };

  String activationFailure(PartnerRegistrationFailure reason) => switch (reason) {
    PartnerRegistrationFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerRegistrationFailure.forbidden => 'ليست لديك صلاحية تفعيل الشركاء.',
    PartnerRegistrationFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    _ => 'تعذر تفعيل الشريك. حاول مجددًا.',
  };
}
