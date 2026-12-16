import '../domain/partner_contact_phone.dart';

/// Arabic texts of the partner contact phone (Admin is Arabic-only).
abstract final class PartnerContactPhoneStrings {
  /// Add-partner form.
  static const addLabel = 'رقم تواصل الشريك (واتساب) - اختياري';
  static const addHelper =
      'الرقم الذي يتواصل عليه الزبائن مع الشريك عبر واتساب، وليس رقم الدخول.';

  /// Edit screen.
  static const entry = 'تعديل رقم تواصل الشريك';
  static const title = 'رقم تواصل الشريك';
  static const label = 'رقم تواصل الشريك (واتساب)';
  static const helper =
      'الرقم الذي يتواصل عليه الزبائن مع الشريك عبر واتساب، وليس رقم الدخول. اتركه فارغًا لإزالته.';
  static const none = 'غير محدد';
  static const save = 'حفظ';
  static const saving = 'جارٍ الحفظ...';
  static const retry = 'إعادة المحاولة';
  static const saved = 'تم حفظ رقم التواصل.';
  static const cleared = 'تمت إزالة رقم التواصل.';
  static String summary(String? phone) => 'رقم تواصل الشريك: ${phone ?? none}';

  /// The message under the field when the server refused the number.
  static const invalidPhone =
      'رقم الهاتف غير صالح. اكتب رقمًا سوريًا مثل 0944123456 أو رقمًا بمفتاح الدولة.';

  static String loadFailure(PartnerContactPhoneFailure reason) => switch (reason) {
    PartnerContactPhoneFailure.notFound => 'لم يعد هذا الشريك موجودًا. حدّث القائمة.',
    PartnerContactPhoneFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerContactPhoneFailure.forbidden => 'ليست لديك صلاحية عرض بيانات الشريك.',
    PartnerContactPhoneFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    _ => 'تعذر تحميل رقم التواصل. حاول مجددًا.',
  };

  static String saveFailure(PartnerContactPhoneFailure reason) => switch (reason) {
    PartnerContactPhoneFailure.invalidPhone => invalidPhone,
    PartnerContactPhoneFailure.notFound => 'لم يعد هذا الشريك موجودًا. حدّث القائمة.',
    PartnerContactPhoneFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerContactPhoneFailure.forbidden => 'ليست لديك صلاحية تعديل رقم التواصل.',
    PartnerContactPhoneFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    PartnerContactPhoneFailure.unknown => 'تعذر الحفظ. حاول مجددًا.',
  };
}
