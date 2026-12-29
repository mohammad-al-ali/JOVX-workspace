import '../domain/membership_sale.dart';

/// Arabic texts of the membership sale (Admin has no localization layer).
final class MembershipSaleStrings {
  const MembershipSaleStrings();

  String get title => 'بيع عضوية';
  String get name => 'اسم العضو';
  String get phone => 'رقم الهاتف';
  String get phoneHelp => 'رقم سوري، أو مع رمز الدولة.';
  String get cardCode => 'رمز البطاقة';
  String get scanCard => 'مسح البطاقة';
  String get recoveryCode => 'رمز الاسترداد (اختياري)';
  String get recoveryCodeHint => 'RC-XXXX-XXXX-XXXX';
  String get recoveryCodeHelp =>
      'المطبوع مع البطاقة. اكتبه كما هو ليستعمله العضو إذا نسي رمزه السري.';
  String get plan => 'الخطة';
  String get submit => 'تسجيل البيع';
  String get retry => 'إعادة المحاولة';
  String get done => 'تم';

  String get required => 'هذا الحقل مطلوب.';
  String get recoveryCodeShape =>
      'الرمز 12 حرفًا أو رقمًا بالشكل RC-XXXX-XXXX-XXXX.';
  String get scanRequired => 'امسح البطاقة.';
  String get noPlans => 'لا توجد خطة عضوية مفعّلة للبيع.';

  String get soldTitle => 'تم تسجيل البيع';
  String get memberNumber => 'رقم العضوية';
  String get expiresAt => 'تنتهي العضوية في';
  String soldNote({required bool sentRecoveryCode}) => sentRecoveryCode
      ? 'سلّم العضو البطاقة ورمز الاسترداد المطبوع معها. يفعّل حسابه من تطبيق الأعضاء.'
      : 'سلّم العضو البطاقة. يفعّل حسابه من تطبيق الأعضاء، ويظهر له عندها رمز الاسترداد.';

  String planLabel(SalePlan plan) {
    final n = plan.durationMonths;
    final months = switch (n) {
      1 => 'شهر',
      2 => 'شهران',
      >= 3 && <= 10 => '$n أشهر',
      _ => '$n شهرًا',
    };
    // The price is isolated: without it "SYP · 12" reads as one left-to-right run.
    return '${plan.name} · \u2068${plan.priceAmount} ${plan.currency == 'SYP' ? 'ل.س' : plan.currency}\u2069 · $months';
  }

  String date(DateTime moment) {
    final local = moment.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year}';
  }

  String plansFailure(MembershipSaleFailure reason) => switch (reason) {
    MembershipSaleFailure.network ||
    MembershipSaleFailure.sessionEnded ||
    MembershipSaleFailure.forbidden => failure(reason),
    _ => 'تعذر تحميل خطط العضوية.',
  };

  String failure(MembershipSaleFailure reason) => switch (reason) {
    MembershipSaleFailure.invalidCardCode =>
      'رمز البطاقة غير صالح. امسح البطاقة من جديد.',
    MembershipSaleFailure.invalidRecoveryCode =>
      'رمز الاسترداد غير صالح. اكتبه كما هو مطبوع مع البطاقة.',
    MembershipSaleFailure.invalidRequest =>
      'البيانات المدخلة غير صالحة. راجعها وحاول مجددًا.',
    MembershipSaleFailure.cardNotAvailable =>
      'هذه البطاقة غير متاحة للبيع: مباعة من قبل أو موقوفة.',
    MembershipSaleFailure.phoneTaken => 'رقم الهاتف مسجل مسبقًا لحساب آخر.',
    MembershipSaleFailure.planNotFound =>
      'الخطة لم تعد موجودة. أغلق النموذج وافتحه من جديد.',
    MembershipSaleFailure.planInactive =>
      'الخطة لم تعد مفعّلة. أغلق النموذج وافتحه من جديد.',
    MembershipSaleFailure.requestIdReused => 'سُجّل هذا البيع من قبل ببيانات مختلفة. أغلق النموذج وتحقق من قائمة الأعضاء قبل البيع من جديد.',
    MembershipSaleFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    MembershipSaleFailure.forbidden => 'ليست لديك صلاحية بيع العضويات.',
    MembershipSaleFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال ثم أعد المحاولة؛ لن يُسجَّل البيع مرتين.',
    MembershipSaleFailure.unknown =>
      'حدث خطأ غير متوقع. أعد المحاولة؛ لن يُسجَّل البيع مرتين.',
  };
}
