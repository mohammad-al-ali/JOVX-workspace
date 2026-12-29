import '../domain/renewal_contact.dart';

/// Arabic texts of the renewal number screen. Admin is Arabic-only and has
/// no localization layer, so the feature keeps its texts here.
abstract final class RenewalContactStrings {
  static const title = 'رقم واتساب الإدارة';
  static const subtitle = 'يفتحه «احصل على البطاقة» وتجديد العضوية';
  static const explanation =
      'عندما يضغط العضو على زر التجديد يُسجَّل طلبه ثم يُفتح واتساب برسالة جاهزة إلى هذا الرقم. '
      'وهو نفس الرقم الذي يفتحه زر «احصل على البطاقة» للزائر وفرد العائلة. '
      'بدون رقم لا يستطيع أحد طلب بطاقة أو تجديد عضويته من التطبيق.';
  static const field = 'رقم الواتساب بالصيغة الدولية';
  static const hint = '+963 9XX XXX XXX';
  static const current = 'الرقم الحالي';
  static const none = 'لا يوجد رقم: طلب البطاقة والتجديد متوقفان في تطبيق العضو.';
  static const save = 'حفظ';
  static const clear = 'حذف الرقم';
  static const saved = 'حُفظ الرقم.';
  static const cleared = 'حُذف الرقم وأُخفي زر التجديد.';
  static const loadFailed = 'تعذر تحميل الرقم.';
  static const retry = 'إعادة المحاولة';
  static const clearTitle = 'حذف رقم التجديد؟';
  static const clearBody = 'سيختفي زر تجديد العضوية من تطبيق العضو حتى تُدخل رقماً جديداً.';
  static const cancel = 'إلغاء';

  static String failure(RenewalContactFailure failure) => switch (failure) {
        RenewalContactFailure.invalidPhone =>
          'الرقم غير صالح. اكتبه بالصيغة الدولية مع رمز الدولة، مثل +963944123456.',
        RenewalContactFailure.forbidden => 'هذا الإعداد للمدير العام فقط.',
        RenewalContactFailure.network => 'تعذر الاتصال بالخادم. حاول مجدداً.',
        RenewalContactFailure.unknown => 'تعذر الحفظ. حاول مجدداً.',
      };
}
