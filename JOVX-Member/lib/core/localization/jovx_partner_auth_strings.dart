/// Texts of the partner sign-in screen and of the partner screens that have not
/// moved to the new server yet (Arabic, RTL).
abstract final class JovxPartnerAuthStrings {
  static const appBarTitle = 'دخول الشريك';
  static const introEyebrow = 'دخول الشريك';
  static const introTitle = 'بوابة شريك JOVX';
  static const introSubtitle = 'أدخل رقم الهاتف ورمز الدخول الذي سلّمته لك الإدارة.';
  static const phoneLabel = 'رقم الهاتف';
  static const pinLabel = 'PIN';
  static const signIn = 'دخول';
  static const signingIn = 'جاري الدخول...';
  static const activateFirstTime = 'تفعيل حساب شريك لأول مرة';
  static const activated = 'تم تفعيل الحساب. أدخل PIN الجديد لتسجيل الدخول.';

  static const defaultPartnerName = 'شريك JOVX';
  static const defaultMemberName = 'عضو JOVX';
  static const defaultBranchName = 'الفرع';

  static const invalidPhone = 'أدخل رقم هاتف سوري صحيح، مثل 09XXXXXXXX.';
  static const invalidPin = 'PIN يجب أن يكون 6 أرقام.';

  static const invalidCredentials = 'رقم الهاتف أو PIN غير صحيح.';
  static const notAPartner = 'هذا الحساب ليس حساب شريك. استخدم شاشة الدخول المناسبة لحسابك.';
  static const network = 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.';
  static const unknown = 'تعذر تسجيل الدخول الآن. حاول مرة أخرى.';

  static String locked(int? minutes) => minutes == null
      ? 'تم قفل الدخول مؤقتاً بسبب محاولات خاطئة. حاول لاحقاً.'
      : 'تم قفل الدخول مؤقتاً. حاول بعد $minutes دقيقة.';

  static String rateLimited(int? minutes) =>
      minutes == null ? 'محاولات كثيرة جداً. حاول لاحقاً.' : 'محاولات كثيرة جداً. حاول بعد $minutes دقيقة.';

  /// A partner screen that still talks to the old server cannot be used with the
  /// new sign-in until its own migration.
  static const featureNotMigrated = 'هذه الشاشة لم تنتقل إلى الخادم الجديد بعد، ولا تعمل حالياً مع حساب الشريك الجديد.';
}
