import '../../renewal_contact/domain/renewal_contact.dart';

/// Arabic texts of the top-up number screen (admin is Arabic-only, no localization layer).
abstract final class WalletTopupContactStrings {
  static const title = 'رقم واتساب شحن محافظ الشركاء';
  static const subtitle = 'يتواصل معه الشريك بعد إرسال طلب الشحن';
  static const explanation =
      'عندما يرسل الشريك طلب شحن لمحفظته يُسجَّل الطلب ثم يُفتح واتساب برسالة جاهزة فيها اسمه وعدد النقاط إلى هذا الرقم. '
      'يتم الدفع خارج النظام بالاتفاق معه هناك، ثم تشحن الإدارة المحفظة. بدون رقم يُرسل الطلب وتظهر للشريك رسالة أن الإدارة ستتواصل معه.';
  static const field = 'رقم الواتساب بالصيغة الدولية';
  static const hint = '+963 9XX XXX XXX';
  static const current = 'الرقم الحالي';
  static const none = 'لا يوجد رقم: لن يفتح واتساب عند الشريك بعد الطلب.';
  static const save = 'حفظ';
  static const clear = 'حذف الرقم';
  static const saved = 'حُفظ الرقم.';
  static const cleared = 'حُذف الرقم.';
  static const loadFailed = 'تعذر تحميل الرقم.';
  static const retry = 'إعادة المحاولة';
  static const clearTitle = 'حذف رقم الشحن؟';
  static const clearBody = 'لن يفتح واتساب عند الشريك بعد طلب الشحن حتى تُدخل رقماً جديداً.';
  static const cancel = 'إلغاء';

  static String failure(RenewalContactFailure failure) => switch (failure) {
        RenewalContactFailure.invalidPhone =>
          'الرقم غير صالح. اكتبه بالصيغة الدولية مع رمز الدولة، مثل +963944123456.',
        RenewalContactFailure.forbidden => 'ليست لديك صلاحية هذا الإعداد.',
        RenewalContactFailure.network => 'تعذر الاتصال بالخادم. حاول مجدداً.',
        RenewalContactFailure.unknown => 'تعذر الحفظ. حاول مجدداً.',
      };
}
