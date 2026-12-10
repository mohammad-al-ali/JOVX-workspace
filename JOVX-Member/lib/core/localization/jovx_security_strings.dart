/// Texts of the member's PIN change and forgotten-PIN reset (Arabic, RTL).
abstract final class JovxSecurityStrings {
  static const changePinTitle = 'تغيير رمز PIN';
  static const changePinSubtitle = 'غيّر رمز الدخول إلى حسابك.';
  static const changePinIntro = 'أدخل رمز PIN الحالي ثم اختر رمزاً جديداً من 6 أرقام.';
  static const currentPin = 'رمز PIN الحالي';
  static const newPin = 'رمز PIN الجديد';
  static const confirmPin = 'تأكيد رمز PIN الجديد';
  static const save = 'تغيير الرمز';
  static const cancel = 'إلغاء';
  static const ok = 'متابعة';

  static const forgotPin = 'نسيت رمز PIN؟';
  static const forgotTitle = 'نسيت رمز PIN';
  static const forgotIntro = 'أدخل رمز الاسترداد المرفق مع بطاقتك ثم اختر رمز PIN جديداً.';
  static const recoveryCode = 'رمز الاسترداد';
  static const recoveryCodeHint = 'RC-XXXX-XXXX-XXXX';
  static const resetAction = 'تعيين الرمز الجديد';

  static const doneTitle = 'تم تغيير رمز PIN';
  static const doneNote = 'لحماية حسابك تم تسجيل الخروج من كل الأجهزة. سجّل الدخول برمز PIN الجديد.';
  static const resetDoneNote = 'رمز الاسترداد المرفق مع بطاقتك ما زال صالحاً. احتفظ به في مكان آمن.';

  static const safetyNote =
      'لا تشارك رمز PIN أو رمز الاسترداد مع أي شخص. فريق JOVX لن يطلب منك هذه الرموز عبر الرسائل أو المكالمات.';

  static const required = 'هذا الحقل مطلوب.';
  static const pinSixDigits = 'رمز PIN يجب أن يتكون من 6 أرقام.';
  static const pinMismatch = 'تأكيد رمز PIN غير مطابق.';
  static const pinSameAsCurrent = 'الرمز الجديد مطابق للرمز الحالي. اختر رمزاً مختلفاً.';

  static const currentPinIncorrect = 'رمز PIN الحالي غير صحيح.';
  static const invalidPin = 'رمز PIN الجديد غير مقبول. اختر 6 أرقام مختلفة.';
  static const invalidRecovery = 'رمز الاسترداد غير صحيح.';
  static const locked = 'محاولات كثيرة. الحساب موقوف مؤقتاً، حاول لاحقاً.';
  static const rateLimited = 'محاولات كثيرة جداً. حاول لاحقاً.';
  static const busy = 'الخدمة مشغولة. أعد المحاولة بعد قليل.';
  static const sessionEnded = 'انتهت جلسة الدخول. سجّل الدخول من جديد.';
  static const network = 'تعذر الاتصال بالخادم. تحقق من الإنترنت ثم أعد المحاولة.';
  static const unknown = 'تعذر تغيير رمز PIN حالياً. حاول مرة أخرى.';
}
