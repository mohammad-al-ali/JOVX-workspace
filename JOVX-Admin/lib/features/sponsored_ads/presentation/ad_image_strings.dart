import '../domain/ad_image_spec.dart';

/// Arabic texts of the ad picture flow (pick, crop, preview, upload). Admin
/// has no localization layer, so the feature keeps its texts here.
abstract final class AdImageStrings {
  static const sectionTitle = 'صورة الإعلان';
  static const pick = 'اختيار صورة';
  static const replace = 'استبدال الصورة';
  static const recrop = 'تعديل القص';
  static const discardPicked = 'إلغاء الصورة المختارة';
  static const emptyBox = 'لم تُختر صورة بعد';
  static const pendingBadge = 'جديدة، تُرفع عند الحفظ';
  static const savedBadge = 'الصورة الحالية';
  static const loadFailed = 'تعذر تحميل الصورة الحالية.';
  static const retryLoad = 'إعادة التحميل';
  static const pickerUnavailable = 'اختيار الصور غير متاح على هذا الجهاز.';
  static const pickerBusy = 'نافذة اختيار الصور مفتوحة بالفعل.';
  static const replaceNote =
      'الصورة الحالية تبقى ظاهرة حتى يتم رفع الجديدة بنجاح. لا يمكن حذف الصورة، فقط استبدالها.';

  static String requirements() =>
      'النسبة ${AdImageSpec.ratioLabel} · JPG أو PNG حتى 2 ميغا · '
      'تُحفظ بحد أقصى ${AdImageSpec.maxEdge} بكسل';

  static const previewTitle = 'معاينة في تطبيق العضو';
  static const previewNone = 'اختر مكاناً واحداً على الأقل لترى المعاينة.';
  static const previewTitlePlaceholder = 'عنوان الإعلان';
  static const previewNoImage = 'ستظهر الصورة هنا';
  static const adMark = 'إعلان';

  static String uploading(int percent) => 'جارٍ رفع الصورة… $percent%';
  static const savingCampaign = 'جارٍ حفظ الحملة…';

  // Crop screen.
  static const cropTitle = 'قص صورة الإعلان';
  static const cropHint =
      'حرّك الصورة وكبّرها حتى يصبح الجزء المهم داخل الإطار. ما داخل الإطار هو ما سيُرفع.';
  static const cropReset = 'إعادة ضبط';
  static const cropDone = 'اعتماد القص';
  static const cropWorking = 'جارٍ القص…';
  static const zoomOut = 'تصغير';
  static const zoomIn = 'تكبير';
  static const cropReadFailed = 'تعذر قراءة الصورة المختارة.';
  static const cropInvalid = 'تعذر تحديد منطقة القص. أعد ضبط الصورة وحاول مجدداً.';
  static const cropMissing = 'ملف الصورة لم يعد متاحاً. اختر الصورة من جديد.';
  static const cropTooBig =
      'الصورة بعد القص أكبر من 2 ميغا. اختر صورة أبسط أو أصغر.';
  static const cropFailed = 'تعذر قص الصورة. حاول مرة أخرى.';

  static String savedButNoImage(String reason) =>
      'حُفظت بيانات الحملة، لكن الصورة لم تُرفع: $reason '
      'اضغط حفظ لإعادة رفع الصورة.';
}
