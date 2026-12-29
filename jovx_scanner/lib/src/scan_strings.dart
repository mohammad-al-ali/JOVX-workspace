/// The words every camera screen shares.
///
/// An app gives its own translation by setting [JovxScanStrings.texts]; the
/// words here are the Arabic ones an app gets until it does.
class JovxScanTexts {
  const JovxScanTexts();

  String get readsByItself => 'سيُقرأ الرمز تلقائياً بعد المسح';
  String get cameraUnavailable => 'تعذر فتح الكاميرا';
  String get permissionHint => 'امنح JOVX إذن الكاميرا من إعدادات الهاتف ثم أعد المحاولة.';
  String get toggleFlash => 'تشغيل أو إيقاف الفلاش';
  String get switchCamera => 'تبديل الكاميرا';
}

abstract final class JovxScanStrings {
  static JovxScanTexts texts = const JovxScanTexts();

  static String get readsByItself => texts.readsByItself;
  static String get cameraUnavailable => texts.cameraUnavailable;
  static String get permissionHint => texts.permissionHint;
  static String get toggleFlash => texts.toggleFlash;
  static String get switchCamera => texts.switchCamera;
}
