/// Arabic texts of the in-app update prompt. Admin is Arabic-only and has no localization layer,
/// so the feature keeps its texts here instead of inline in widgets.
final class AppUpdateStrings {
  const AppUpdateStrings();

  String get updateAvailableTitle => 'يتوفر تحديث جديد';
  String get updateRequiredTitle => 'تحديث مطلوب';
  String get updateRequiredBody => 'هذه النسخة لم تعد مدعومة. حدّث التطبيق للمتابعة.';
  String updateVersionLine(String version, int megabytes) => 'الإصدار $version · $megabytes ميغابايت';
  String get updateNow => 'تحديث الآن';
  String get updateLater => 'لاحقاً';
  String get updateRetry => 'إعادة المحاولة';
  String get updateOpenInBrowser => 'تنزيل من المتصفح';
  String updateDownloading(int percent) => 'جارٍ التنزيل… $percent%';
  String get updateInstallHint => 'اكتمل التنزيل. أكمل التثبيت من نافذة النظام.';
  String get updateFailedNetwork => 'تعذر تنزيل التحديث. تحقق من الإنترنت وحاول مجدداً.';
  String get updateFailedIntegrity => 'الملف الذي تم تنزيله غير سليم ولم يُثبَّت. حاول مجدداً.';
  String get updateFailedInstall => 'تعذر فتح مثبّت التطبيقات. اسمح بتثبيت التطبيقات من JOVX Admin ثم حاول مجدداً.';
}
