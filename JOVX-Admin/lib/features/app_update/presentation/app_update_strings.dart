/// Arabic texts of the in-app update prompt and page, worded as in the member app. Admin is
/// Arabic-only and has no localization layer, so the feature keeps its texts here instead of
/// inline in widgets.
final class AppUpdateStrings {
  const AppUpdateStrings();

  /// A version number kept left to right inside right-to-left text, so
  /// `1.2.3+2004` is not shown back to front.
  String _leftToRight(String value) => '\u2066$value\u2069';

  String get updateAvailableTitle => 'يتوفر تحديث جديد';
  String get updateRequiredTitle => 'تحديث مطلوب';
  String get updateRequiredBody => 'هذه النسخة لم تعد مدعومة. حدّث التطبيق للمتابعة.';
  String updateVersionLine(String version, int megabytes) => 'الإصدار ${_leftToRight(version)} · $megabytes ميغابايت';

  // The update page and its entry in the account sheet.
  String get updatePageTitle => 'تحديث التطبيق';
  String updateInstalledVersion(String version) => 'الإصدار ${_leftToRight(version)}';
  String get updateChecking => 'جارٍ التحقق…';
  String get updateUpToDate => 'تطبيقك محدّث';
  String get updateCheckAgain => 'التحقق من جديد';
  String get updateCheckFailed => 'تعذر التحقق من التحديثات';
  String get updateDownloadingTitle => 'جارٍ تنزيل التحديث';
  String updateRequiredAfter(DateTime date) {
    String two(int part) => part.toString().padLeft(2, '0');
    return 'إجباري بعد ${two(date.day)}/${two(date.month)}/${date.year}';
  }

  String get updateNow => 'تحديث الآن';
  String get updateLater => 'لاحقاً';
  String get updateRetry => 'إعادة المحاولة';
  String get updateOpenInBrowser => 'تنزيل من المتصفح';
  String get updateResume => 'متابعة التنزيل';
  String updateDownloaded(int percent, int done, int total) => 'تم تنزيل $done من $total ميغابايت ($percent%)';
  String get updateDownloadHint => 'إذا ضعف الاتصال أو انقطع، يُستكمل التنزيل من حيث توقف.';
  String updateKept(int done, int total) => 'تم حفظ $done من $total ميغابايت، والمتابعة تبدأ من حيث توقف التنزيل.';
  String get updateInstallHint => 'اكتمل التنزيل. أكمل التثبيت من نافذة النظام.';
  String get updateCancel => 'إيقاف التنزيل';
  String get updateFailedNetwork => 'تعذر تنزيل التحديث. تحقق من الإنترنت وحاول مجدداً.';
  String get updateFailedIntegrity => 'الملف الذي تم تنزيله غير سليم ولم يُثبَّت. حاول مجدداً.';
  String get updateFailedTimeout => 'توقف التنزيل لأن الاتصال بطيء جداً أو انقطع. حاول مجدداً على شبكة أقوى.';
  String get updateFailedOffline => 'لا يوجد اتصال بالإنترنت. اتصل بالإنترنت ثم حاول مجدداً.';
  String get updateFailedTooLarge => 'الملف أكبر من حجم التحديث المعلن، فأوقفنا التنزيل. حاول لاحقاً.';
  String get updateFailedStorage => 'لا توجد مساحة كافية على الهاتف. احذف بعض الملفات ثم حاول مجدداً.';
  String get updateFailedInstall => 'تعذر فتح مثبّت التطبيقات. اسمح بتثبيت التطبيقات من JOVX Admin ثم حاول مجدداً.';
}
