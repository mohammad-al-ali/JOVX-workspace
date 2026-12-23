import '../domain/points_banner.dart';

/// Arabic texts of the points banner screen. Admin has no localization layer,
/// so the feature keeps its texts here.
abstract final class PointsBannerStrings {
  static const tileTitle = 'بانر النقاط';
  static const tileSubtitle = 'بانر واحد يظهر لحاملي البطاقة وأفراد العائلة';
  static const screenTitle = 'بانر النقاط';
  static const intro =
      'بانر واحد (صورة وعنوان ونص، بلا رابط) يظهر في صفحة النقاط ومتجر النقاط. '
      'إن كان مطفأً أو فارغاً يختفي مكانه.';
  static const enabledSwitch = 'إظهار البانر للأعضاء';
  static const titleLabel = 'العنوان';
  static const textLabel = 'النص';
  static const imageTitle = 'الصورة (اختيارية)';
  static const imageRequirements = 'JPG أو PNG حتى 2 ميغا.';
  static const noImage = 'لا توجد صورة';
  static const pickImage = 'اختيار صورة';
  static const replaceImage = 'استبدال الصورة';
  static const removeImage = 'حذف الصورة';
  static const previewTitle = 'معاينة كما يراها العضو';
  static const previewTitlePlaceholder = 'العنوان';
  static const previewTextPlaceholder = 'النص';
  static const previewHidden = 'لن يظهر للأعضاء الآن.';
  static const previewVisible = 'سيظهر للأعضاء بعد الحفظ.';
  static const statusVisible = 'ظاهر للأعضاء الآن';
  static const statusHidden = 'غير ظاهر للأعضاء الآن';
  static const save = 'حفظ';
  static const saved = 'حُفظ البانر.';
  static const imageSaved = 'رُفعت الصورة.';
  static const imageRemoved = 'حُذفت الصورة.';
  static const retry = 'إعادة المحاولة';
  static const loadFailed = 'تعذر تحميل البانر. تحقق من الاتصال ثم أعد المحاولة.';
  static const pickerUnavailable = 'اختيار الصور غير متاح على هذا الجهاز.';
  static const imageLoadFailed = 'تعذر تحميل الصورة.';
  static const emptyWhileEnabled = 'اكتب العنوان والنص قبل إظهار البانر.';

  static String updatedBy(String name) => 'آخر تعديل بواسطة $name';

  static String failureText(PointsBannerFailure failure) => switch (failure) {
    PointsBannerFailure.invalidTitle =>
      'العنوان سطر واحد حتى 60 حرفاً.',
    PointsBannerFailure.invalidText => 'النص سطر واحد حتى 140 حرفاً.',
    PointsBannerFailure.invalidBanner => emptyWhileEnabled,
    PointsBannerFailure.imageTooLarge =>
      'الصورة أكبر من 2 ميغا. اختر صورة أصغر.',
    PointsBannerFailure.imageType =>
      'الصورة يجب أن تكون JPG أو PNG سليمة. اختر ملفاً آخر.',
    PointsBannerFailure.imageBusy =>
      'يجري رفع صورة أخرى الآن. انتظر قليلاً ثم أعد المحاولة.',
    PointsBannerFailure.imageStorage =>
      'تخزين الصور غير متاح الآن. حاول بعد قليل.',
    PointsBannerFailure.forbidden => 'ليست لديك صلاحية إدارة الإعلانات.',
    PointsBannerFailure.network =>
      'تعذر الاتصال. تحقق من الإنترنت ثم أعد المحاولة.',
    PointsBannerFailure.unknown => 'حدث خطأ غير متوقع. حاول مرة أخرى.',
  };
}
