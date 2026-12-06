import '../domain/store_categories.dart';

/// Arabic texts of the store categories screen. Admin is Arabic-only and has
/// no localization layer, so the feature keeps its texts here.
abstract final class StoreCategoriesStrings {
  static const tab = 'تصنيفات المتاجر';
  static const title = 'تصنيفات المتاجر';
  static const add = 'تصنيف جديد';
  static const dragHint = 'اسحب لتغيير الترتيب في التطبيق';
  static const loadFailed = 'تعذر تحميل التصنيفات من الخادم الجديد.';
  static const retry = 'إعادة المحاولة';
  static const empty = 'لا توجد تصنيفات بعد.';
  static const visible = 'ظاهر';
  static const hidden = 'مخفي';
  static const noIcon = 'بلا أيقونة';
  static const rename = 'إعادة تسمية';
  static const changeIcon = 'تغيير الأيقونة';
  static const hide = 'إخفاء من التطبيق';
  static const show = 'إظهار في التطبيق';
  static const delete = 'حذف';
  static const deleteOnlyEmpty = 'الحذف للتصنيف الفارغ فقط؛ أخفِه بدلاً من ذلك.';
  static const name = 'اسم التصنيف';
  static const nameHint = 'مطاعم';
  static const save = 'حفظ';
  static const cancel = 'إلغاء';
  static const created = 'أُضيف التصنيف.';
  static const saved = 'حُفظ.';
  static const iconSaved = 'حُفظت الأيقونة.';
  static const deleted = 'حُذف التصنيف.';
  static const orderSaved = 'حُفظ الترتيب.';
  static const hiddenNote =
      'المخفي يختفي من شرائح التطبيق فقط؛ متاجره تبقى في القائمة والبحث.';

  static String deleteTitle(String name) => 'حذف «$name»؟';
  static const deleteBody = 'لا يمكن التراجع عن الحذف.';

  static String stores(AdminStoreCategory category) {
    final count = category.storeCount;
    final all = switch (count) {
      0 => 'لا متاجر',
      1 => 'متجر واحد',
      2 => 'متجران',
      <= 10 => '$count متاجر',
      _ => '$count متجراً',
    };
    if (count == 0 || category.listedStoreCount == count) return all;
    return '$all · ${category.listedStoreCount} ظاهرة للأعضاء';
  }

  static String failure(StoreCategoryFailure reason) => switch (reason) {
    StoreCategoryFailure.nameTaken => 'يوجد تصنيف بهذا الاسم.',
    StoreCategoryFailure.invalidName =>
      'الاسم سطر واحد من 1 إلى 60 حرفاً.',
    StoreCategoryFailure.hasStores =>
      'للتصنيف متاجر فلا يُحذف؛ أخفِه بدلاً من ذلك.',
    StoreCategoryFailure.notFound =>
      'لم يعد هذا التصنيف موجوداً. حدّث القائمة.',
    StoreCategoryFailure.invalidOrder =>
      'تغيّرت التصنيفات على الخادم. حدّث القائمة ثم أعد الترتيب.',
    StoreCategoryFailure.imageTooLarge => 'الصورة أكبر من 2 ميغابايت.',
    StoreCategoryFailure.imageType => 'اختر صورة JPEG أو PNG.',
    StoreCategoryFailure.imageBusy =>
      'رفع آخر يجري الآن. أعد المحاولة بعد قليل.',
    StoreCategoryFailure.imageStorage =>
      'تعذر حفظ الصورة على الخادم الآن.',
    StoreCategoryFailure.forbidden => 'لا تملك صلاحية تعديل التصنيفات.',
    StoreCategoryFailure.network => 'تحقق من الاتصال ثم أعد المحاولة.',
    StoreCategoryFailure.unknown => 'تعذر الحفظ. أعد المحاولة.',
  };
}
