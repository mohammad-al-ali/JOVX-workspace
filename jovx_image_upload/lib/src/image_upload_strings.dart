/// Texts of the shared pick, crop and preview screens.
///
/// An app gives its own translation by setting [ImageUploadStrings.texts]; the
/// words here are the Arabic ones an app gets until it does.
class ImageUploadTexts {
  const ImageUploadTexts();

  String get previewTitle => 'معاينة الصورة';
  String get asShown => 'كما ستظهر';
  String get wholePicture => 'الصورة كاملة';
  String get upload => 'رفع الصورة';
  String get use => 'اعتماد الصورة';
  String get pickAnother => 'اختيار صورة أخرى';
  String get recrop => 'تعديل القص';
  String get cancel => 'إلغاء';
  String get close => 'إغلاق';
  String get unreadable => 'تعذر قراءة الصورة المختارة. اختر صورة أخرى.';

  String tooLarge(String size) => 'الصورة أكبر من $size. اختر صورة أصغر.';
  String sizeOf(String size) => 'حجم الملف: $size';
  String kilobytes(String value) => '$value كيلوبايت';
  String megabytes(String value) => '$value ميغا';

  // Crop screen.
  String get cropTitle => 'قص الصورة';
  String get cropHint => 'حرّك الصورة وكبّرها حتى يصبح الجزء المهم داخل الإطار. ما داخل الإطار هو ما سيُرفع.';
  String get cropReset => 'إعادة ضبط';
  String get cropDone => 'اعتماد القص';
  String get cropWorking => 'جارٍ القص…';
  String get zoomOut => 'تصغير';
  String get zoomIn => 'تكبير';
  String get cropInvalid => 'تعذر تحديد منطقة القص. أعد ضبط الصورة وحاول مجدداً.';
  String get cropMissing => 'ملف الصورة لم يعد متاحاً. اختر الصورة من جديد.';
  String get cropTooBig => 'الصورة بعد القص أكبر من 2 ميغا. اختر صورة أبسط أو أصغر.';
  String get cropFailed => 'تعذر قص الصورة. حاول مرة أخرى.';
}

abstract final class ImageUploadStrings {
  static ImageUploadTexts texts = const ImageUploadTexts();

  static String get previewTitle => texts.previewTitle;
  static String get asShown => texts.asShown;
  static String get wholePicture => texts.wholePicture;
  static String get upload => texts.upload;
  static String get use => texts.use;
  static String get pickAnother => texts.pickAnother;
  static String get recrop => texts.recrop;
  static String get cancel => texts.cancel;
  static String get close => texts.close;
  static String get unreadable => texts.unreadable;

  static String tooLarge(int maxBytes) => texts.tooLarge(_size(maxBytes));

  static String sizeOf(int bytes) => texts.sizeOf(_size(bytes));

  static String _size(int bytes) {
    if (bytes < 1024 * 1024) return texts.kilobytes('${(bytes / 1024).ceil()}');
    final megabytes = (bytes / (1024 * 1024)).toStringAsFixed(1);
    return texts.megabytes(megabytes.endsWith('.0') ? megabytes.substring(0, megabytes.length - 2) : megabytes);
  }

  static String get cropTitle => texts.cropTitle;
  static String get cropHint => texts.cropHint;
  static String get cropReset => texts.cropReset;
  static String get cropDone => texts.cropDone;
  static String get cropWorking => texts.cropWorking;
  static String get zoomOut => texts.zoomOut;
  static String get zoomIn => texts.zoomIn;
  static String get cropInvalid => texts.cropInvalid;
  static String get cropMissing => texts.cropMissing;
  static String get cropTooBig => texts.cropTooBig;
  static String get cropFailed => texts.cropFailed;
}
