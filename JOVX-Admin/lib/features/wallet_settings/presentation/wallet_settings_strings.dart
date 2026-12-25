import '../domain/wallet_settings.dart';

/// Arabic texts of the wallet limits page (Admin has no localization layer).
abstract final class WalletSettingsStrings {
  static const title = 'إعدادات المحافظ';
  static const intro = 'تسري هذه الحدود على محافظ كل الشركاء. كل القيم بالنقاط.';
  static const topupSection = 'حدود طلب الشحن';
  static const minTopup = 'أقل شحن';
  static const minTopupHelper = 'أصغر عدد نقاط يطلبه الشريك في المرة الواحدة.';
  static const maxTopup = 'أكبر شحن';
  static const maxTopupHelper = 'أكبر عدد نقاط يطلبه الشريك في المرة الواحدة.';
  static const lowSection = 'تنبيه الرصيد المنخفض';
  static const threshold = 'حد الرصيد المنخفض';
  static const thresholdHelper = 'تُعلَّم المحفظة منخفضة إذا نزل رصيدها عن هذا الحد. 0 يلغي التنبيه.';
  static const points = 'نقطة';
  static const save = 'حفظ';
  static const saving = 'جارٍ الحفظ…';
  static const saved = 'تم حفظ إعدادات المحافظ.';
  static const minRequired = 'أدخل عددًا من 1 فأكثر.';
  static const maxBelowMin = 'أكبر شحن لا يكون أقل من أقل شحن.';
  static const thresholdRequired = 'أدخل 0 أو أكثر.';

  static String failure(WalletSettingsFailure reason) => switch (reason) {
    WalletSettingsFailure.invalidLimits => 'رفض الخادم هذه الحدود. راجع القيم وحاول مجددًا.',
    WalletSettingsFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    WalletSettingsFailure.forbidden => 'ليست لديك صلاحية إدارة محافظ الشركاء.',
    WalletSettingsFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    WalletSettingsFailure.unknown => 'حدث خطأ غير متوقع. حاول مجددًا.',
  };
}
