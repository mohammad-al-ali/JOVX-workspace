import '../domain/ad_image_spec.dart';

/// Arabic texts of the ad picture flow (pick, crop, preview, upload). Admin
/// has no localization layer, so the feature keeps its texts here.
abstract final class AdImageStrings {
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

  static const previewTitle = 'الصورة كما يراها العضو';
  static const cardText = 'النص';
  static const cardPlaces = 'أين يظهر';
  static const cardTarget = 'عند الضغط يفتح';
  static const cardPeriod = 'المدة';
  static const advanced = 'إعدادات متقدمة';
  static const previewTitlePlaceholder = 'عنوان الإعلان';
  static const adMark = 'إعلان';

  static String uploading(int percent) => 'جارٍ رفع الصورة… $percent%';
  static const savingCampaign = 'جارٍ حفظ الحملة…';

  static String savedButNoImage(String reason) =>
      'حُفظت بيانات الحملة، لكن الصورة لم تُرفع: $reason '
      'اضغط حفظ لإعادة رفع الصورة.';
}
