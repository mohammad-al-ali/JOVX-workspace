import '../domain/partner_registration.dart';

/// Arabic texts of the add-partner flow (Admin has no localization layer).
final class PartnerRegistrationStrings {
  const PartnerRegistrationStrings();

  String get city => 'المدينة';
  String get address => 'المنطقة';
  String get addressDetails => 'تفاصيل العنوان (اختياري)';
  String get pickCategory => 'اختر التصنيف';
  String get pickCity => 'اختر المدينة';
  String get pickAddress => 'اختر المنطقة';
  String get chooseAll => 'اختر التصنيف والمدينة والمنطقة.';
  String get optionsLoading => 'تعذر تحميل التصنيفات والمدن.';
  String get retryActivation => 'إعادة التفعيل';
  String get close => 'إغلاق';

  String created(String partner) =>
      'تم إنشاء الشريك "$partner" وتفعيله. قد لا يظهر في القائمة حتى التحديث التالي.';

  String notActivatedTitle(String partner) => 'لم يكتمل تفعيل "$partner"';
  String notActivatedBody(String reason) =>
      'تم إنشاء الشريك لكنه لم يُفعَّل بعد ($reason). يمكنك إعادة محاولة التفعيل فقط دون إنشائه من جديد.';

  String failure(PartnerRegistrationFailure reason) => switch (reason) {
    PartnerRegistrationFailure.invalidLocationOrCategory =>
      'التصنيف أو المدينة أو المنطقة غير صالحة. حدّث الصفحة واختر من جديد.',
    PartnerRegistrationFailure.phoneTaken => 'رقم الهاتف مسجل مسبقًا لحساب آخر.',
    PartnerRegistrationFailure.invalidPhone => 'رقم الهاتف غير صالح. راجع رقم الدخول ورقم تواصل الشريك.',
    PartnerRegistrationFailure.invalidDiscount => 'الخصم يقبل خانتين عشريتين كحد أقصى.',
    PartnerRegistrationFailure.invalidRequest => 'البيانات المدخلة غير صالحة. راجعها وحاول مجددًا.',
    PartnerRegistrationFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerRegistrationFailure.forbidden => 'ليست لديك صلاحية إضافة شريك.',
    PartnerRegistrationFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    PartnerRegistrationFailure.unknown => 'حدث خطأ غير متوقع. حاول مجددًا.',
  };
}
