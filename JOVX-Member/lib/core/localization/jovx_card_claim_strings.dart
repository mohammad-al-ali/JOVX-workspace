import '../../features/card/domain/card_claim_repository.dart';

/// Words on the card activation screen (first PIN with the physical card).
abstract final class JovxCardClaimStrings {
  static const title = 'تفعيل بطاقة JOVX';

  // Scan step.
  static const cameraUnavailable = 'تعذر فتح الكاميرا';
  static const cameraPermissionHint =
      'يمكنك مسح البطاقة بعد منح JOVX إذن الكاميرا من إعدادات الهاتف، أو كتابة رمز البطاقة يدوياً.';
  static const scanHint = 'ضع باركود البطاقة داخل الإطار';
  static const scanSubHint = 'سيُقرأ الرمز تلقائياً بعد المسح';
  static const typeCode = 'كتابة الرمز يدوياً';
  static const toggleFlash = 'تشغيل أو إيقاف الفلاش';
  static const switchCamera = 'تبديل الكاميرا';
  static const rescan = 'إعادة المسح';

  // Form step.
  static const formHeading = 'فعّل بطاقتك';
  static const formIntro = 'اكتب رقم الهاتف الذي سجّله البائع عند البيع، ثم اختر رمزاً سرياً من 6 أرقام.';
  static const cardCodeLabel = 'رمز البطاقة';
  static const phoneLabel = 'رقم الهاتف';
  static const pinLabel = 'الرمز السري (6 أرقام)';
  static const pinConfirmLabel = 'تأكيد الرمز السري';
  static const submit = 'تفعيل البطاقة';
  static const submitting = 'جارٍ التفعيل...';

  // Recovery step (an older membership only).
  static const recoveryHeading = 'احفظ رمز الاسترجاع';
  static const recoveryIntro = 'يظهر هذا الرمز الآن فقط. تحتاجه إذا نسيت الرمز السري. لا ترسله لأي شخص.';
  static const recoveryCopy = 'نسخ الرمز';
  static const recoveryCopied = 'تم نسخ رمز الاسترجاع.';
  static const recoverySaved = 'حفظت رمز الاسترجاع في مكان آمن.';
  static const recoveryContinue = 'متابعة';
  static const recoveryLeaveBlocked = 'احفظ رمز الاسترجاع وأكّد الحفظ قبل مغادرة هذه الخطوة.';
  static const recoveryUnconfirmed = 'أكّد أنك حفظت رمز الاسترجاع قبل المتابعة.';

  // Done step.
  static const doneHeading = 'تم تفعيل البطاقة';
  static const doneBody = 'بطاقتك مفعّلة الآن. سجّل الدخول برقم هاتفك والرمز السري الذي اخترته.';
  static const doneButton = 'العودة إلى تسجيل الدخول';

  /// The message for [problem]. [retryAfter] is the wait the server asked for.
  static String problem(CardClaimProblem problem, {Duration? retryAfter}) => switch (problem) {
        CardClaimProblem.unreadableCard => 'رمز البطاقة غير مقروء. أعد مسح البطاقة أو اكتب الرمز كما هو مطبوع.',
        CardClaimProblem.phoneMissing => 'أدخل رقم الهاتف.',
        CardClaimProblem.pinFormat => 'الرمز السري يجب أن يكون 6 أرقام.',
        CardClaimProblem.pinMismatch => 'تأكيد الرمز السري غير مطابق.',
        // One message for an unknown card and a wrong phone: it never says which.
        CardClaimProblem.rejected => 'تعذر تفعيل البطاقة. تحقق من رمز البطاقة ورقم الهاتف وحاول مرة أخرى.',
        CardClaimProblem.invalidRequest => 'البيانات المدخلة غير صالحة. راجعها وحاول مرة أخرى.',
        CardClaimProblem.weakPin => 'اختر رمزاً سرياً أصعب في التخمين، ولا تستخدم أرقاماً متكررة أو متسلسلة.',
        CardClaimProblem.suspended => 'هذه البطاقة موقوفة حالياً. تواصل مع إدارة JOVX.',
        CardClaimProblem.alreadyClaimed => 'هذه البطاقة مفعّلة مسبقاً. سجّل الدخول برقم هاتفك والرمز السري.',
        CardClaimProblem.tooLarge => 'البيانات المرسلة كبيرة جداً. تحقق من رمز البطاقة وحاول مرة أخرى.',
        CardClaimProblem.rateLimited => retryAfter == null
            ? 'محاولات كثيرة. حاول بعد قليل.'
            : 'محاولات كثيرة. حاول بعد ${_minutes(retryAfter)} دقيقة.',
        CardClaimProblem.network => 'تعذر الاتصال بالخادم. تحقق من الإنترنت وحاول مجدداً.',
        CardClaimProblem.unknown => 'تعذر إكمال التفعيل. حاول مرة ثانية.',
      };

  static int _minutes(Duration wait) => (wait.inSeconds / 60).ceil().clamp(1, 1440);
}
