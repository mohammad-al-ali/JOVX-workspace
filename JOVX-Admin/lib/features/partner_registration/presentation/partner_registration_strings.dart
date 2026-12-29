import '../domain/partner_registration.dart';

/// Arabic texts of the add-partner flow (Admin has no localization layer).
final class PartnerRegistrationStrings {
  const PartnerRegistrationStrings();

  String get title => 'إضافة شريك';
  String get intro => 'أربع خطوات قصيرة. يصبح الشريك فعّالًا فور الإنشاء.';
  String get submit => 'إنشاء الشريك';
  String get submitting => 'جارٍ الإنشاء…';
  String get discardTitle => 'تجاهل البيانات؟';
  String get discardBody => 'لم يُنشأ الشريك بعد. الخروج الآن يمسح ما أدخلته.';
  String get discardConfirm => 'خروج';

  String get partnerSection => 'بيانات الشريك';
  String get name => 'اسم الشريك';
  String get nameHelper => 'يظهر للأعضاء اسمًا للمتجر.';
  String get nameRequired => 'أدخل اسم شريك صحيح.';
  String get category => 'التصنيف';
  String get pickCategory => 'اختر التصنيف';
  String get categoryRequired => 'اختر التصنيف.';

  String get locationSection => 'العنوان';
  String get city => 'المدينة';
  String get cityRequired => 'اختر المدينة.';
  String get address => 'المنطقة';
  String get addressRequired => 'اختر المنطقة.';
  String get pickCityFirst => 'اختر المدينة أولًا.';
  String get addressDetails => 'تفاصيل العنوان (اختياري)';

  String get loginSection => 'الدخول إلى التطبيق';
  String get phone => 'رقم هاتف الدخول';
  String get phoneHelper => 'يدخل به الشريك إلى التطبيق. رقم سوري، أو مع رمز الدولة.';
  String get phoneRequired => 'أدخل رقم هاتف الدخول.';
  String get pin => 'رمز سري مؤقت من 6 أرقام';
  String get pinHint => '000000';
  String get pinHelper => 'سيُطلب من الشريك تغيير هذا الرمز إجباريًا عند أول دخول.';
  String get pinNew => 'توليد رمز سري جديد';
  String get pinLength => 'الرمز السري المؤقت يجب أن يكون 6 أرقام.';
  String get pinWeak => 'اختر رمزًا سريًا مؤقتًا أقوى وتجنب الأرقام المتكررة أو المتسلسلة.';

  String get termsSection => 'الخصم والتواصل';
  String get discount => 'الخصم الافتراضي';
  String get discountHint => 'أدخل نسبة الخصم';
  String get discountHelper => 'أقل خصم يحصل عليه العضو عند هذا الشريك.';
  String get discountRange => 'الخصم يجب أن يكون بين 0 و100%.';

  String get noCategories => 'لا توجد تصنيفات متاجر بعد. أضف تصنيفًا من «تصنيفات المتاجر» أولًا.';
  String get noCities => 'لا توجد مدن أو مناطق معرّفة على الخادم بعد.';

  String get fixFields => 'راجع الحقول المعلّمة بالأحمر.';
  String get chooseAll => 'اختر التصنيف والمدينة والمنطقة.';
  String get retryActivation => 'إعادة التفعيل';
  String get close => 'إغلاق';

  String get doneTitle => 'تم إنشاء الشريك';
  String doneBody(String partner) => 'أصبح «$partner» شريكًا فعّالًا ويمكنه الدخول الآن.';
  String get credentialsTitle => 'بيانات دخول الشريك';
  String get credentialsNote => 'أرسل هذه البيانات للشريك. سيُجبر على إنشاء رمز سري دائم عند أول دخول.';
  String get credentialsOnce => 'لن يظهر هذا الرمز مرة أخرى. إن ضاع، أعد تعيينه من ملف الشريك.';
  String get credentialPhone => 'الهاتف';
  String get credentialPin => 'الرمز السري المؤقت';
  String get copy => 'نسخ البيانات';
  String get copied => 'تم نسخ بيانات الدخول.';
  String copyText(String phone, String pin) => 'JOVX\nالهاتف: $phone\nالرمز السري المؤقت: $pin';
  String get openFile => 'فتح ملف الشريك';
  String get done => 'تم';

  String created(String partner) =>
      'تم إنشاء الشريك "$partner" وتفعيله. قد لا يظهر في القائمة حتى التحديث التالي.';

  String notActivatedTitle(String partner) => 'لم يكتمل تفعيل "$partner"';
  String notActivatedBody(String reason) =>
      'تم إنشاء الشريك لكنه لم يُفعَّل بعد ($reason). يمكنك إعادة محاولة التفعيل فقط دون إنشائه من جديد.';
  String get notActivatedLater => 'يمكنك أيضًا تفعيله لاحقًا من قائمة الشركاء (زر «تفعيل»).';

  String failure(PartnerRegistrationFailure reason) => switch (reason) {
    PartnerRegistrationFailure.invalidLocationOrCategory =>
      'التصنيف أو المدينة أو المنطقة غير صالحة. حدّث الصفحة واختر من جديد.',
    PartnerRegistrationFailure.phoneTaken => 'رقم الهاتف مسجل مسبقًا لحساب آخر.',
    PartnerRegistrationFailure.invalidPhone => 'رقم الهاتف غير صالح. راجع رقم الدخول ورقم تواصل الشريك.',
    PartnerRegistrationFailure.invalidDiscount => 'الخصم يقبل خانتين عشريتين كحد أقصى.',
    PartnerRegistrationFailure.weakPin => pinWeak,
    PartnerRegistrationFailure.invalidRequest => 'البيانات المدخلة غير صالحة. راجعها وحاول مجددًا.',
    PartnerRegistrationFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerRegistrationFailure.forbidden => 'ليست لديك صلاحية إضافة شريك.',
    PartnerRegistrationFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    PartnerRegistrationFailure.unknown => 'حدث خطأ غير متوقع. حاول مجددًا.',
  };
}
