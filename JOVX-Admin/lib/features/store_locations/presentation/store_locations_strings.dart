import '../domain/store_locations.dart';

/// Arabic texts of the store locations screen (Admin is Arabic-only).
abstract final class StoreLocationsStrings {
  static const entry = 'مواقع المتاجر على الخريطة';
  static String title(String partner) => 'مواقع متاجر «$partner»';
  static const hint =
      'اضغط متجراً لتحديد موقعه على الخريطة؛ بالموقع يرى الأعضاء المسافة ويُرتَّب المتجر في «الأقرب».';
  static const noLocation = 'بلا موقع';
  static const loadFailed = 'تعذر تحميل المتاجر من الخادم الجديد.';
  static const retry = 'إعادة المحاولة';
  static const empty = 'لا متاجر لهذا الشريك على الخادم الجديد.';
  static const saved = 'حُفظ موقع المتجر.';
  static const suspended = 'موقوف';
  static const pending = 'بانتظار التفعيل';

  static String place(PartnerStore store) => [
    store.categoryName,
    store.cityName,
    store.addressName,
  ].where((part) => part.trim().isNotEmpty).join(' · ');

  static String coordinates(PartnerStore store) =>
      '${store.latitude!.toStringAsFixed(6)}, ${store.longitude!.toStringAsFixed(6)}';

  static String failure(StoreLocationFailure reason) => switch (reason) {
    StoreLocationFailure.notFound => 'لم يعد هذا المتجر موجوداً. حدّث القائمة.',
    StoreLocationFailure.invalid =>
      'رفض الخادم حفظ هذا المتجر؛ تحقق من الإحداثيات ومن تصنيف المتجر وعنوانه.',
    StoreLocationFailure.forbidden => 'لا تملك صلاحية تعديل المتاجر.',
    StoreLocationFailure.network => 'تحقق من الاتصال ثم أعد المحاولة.',
    StoreLocationFailure.unknown => 'تعذر الحفظ. أعد المحاولة.',
  };
}
