/// Arabic texts of the shared pick, crop and preview screens.
abstract final class ImageUploadStrings {
  static const previewTitle = 'معاينة الصورة';
  static const asShown = 'كما ستظهر';
  static const wholePicture = 'الصورة كاملة';
  static const upload = 'رفع الصورة';
  static const use = 'اعتماد الصورة';
  static const pickAnother = 'اختيار صورة أخرى';
  static const recrop = 'تعديل القص';
  static const cancel = 'إلغاء';
  static const close = 'إغلاق';
  static const unreadable = 'تعذر قراءة الصورة المختارة. اختر صورة أخرى.';

  static String tooLarge(int maxBytes) =>
      'الصورة أكبر من ${_size(maxBytes)}. اختر صورة أصغر.';

  static String sizeOf(int bytes) => 'حجم الملف: ${_size(bytes)}';

  static String _size(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} كيلوبايت';
    final megabytes = (bytes / (1024 * 1024)).toStringAsFixed(1);
    return '${megabytes.endsWith('.0') ? megabytes.substring(0, megabytes.length - 2) : megabytes} ميغا';
  }

  // Crop screen.
  static const cropTitle = 'قص الصورة';
  static const cropHint =
      'حرّك الصورة وكبّرها حتى يصبح الجزء المهم داخل الإطار. ما داخل الإطار هو ما سيُرفع.';
  static const cropReset = 'إعادة ضبط';
  static const cropDone = 'اعتماد القص';
  static const cropWorking = 'جارٍ القص…';
  static const zoomOut = 'تصغير';
  static const zoomIn = 'تكبير';
  static const cropInvalid = 'تعذر تحديد منطقة القص. أعد ضبط الصورة وحاول مجدداً.';
  static const cropMissing = 'ملف الصورة لم يعد متاحاً. اختر الصورة من جديد.';
  static const cropTooBig = 'الصورة بعد القص أكبر من 2 ميغا. اختر صورة أبسط أو أصغر.';
  static const cropFailed = 'تعذر قص الصورة. حاول مرة أخرى.';
}
