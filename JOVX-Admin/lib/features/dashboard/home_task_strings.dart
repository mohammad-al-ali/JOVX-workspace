import 'home_needs_controller.dart';

/// Labels of the home task cards.
abstract final class HomeTaskStrings {
  static const cards = 'البطاقات';
  static const membersAndFamilies = 'مراجعة بيانات الأعضاء وبطاقاتهم وأفراد العائلة';

  static const needsTitle = 'يحتاج قرارك';
  static const counting = 'جارٍ التحميل…';
  static const countFailed = 'تعذر التحديث';

  static const nothingWaits = 'لا شيء ينتظر قرارك';
  static const waitsForYou = 'بانتظار قرارك';
  static const heroDetail = 'مراجعات وطلبات ورسائل تحتاج متابعتك';
  static const clearDetail = 'كل المراجعات والطلبات منجزة.';

  static const shortcutsTitle = 'اختصارات';
  static const shortcutSale = 'بيع عضوية';
  static const shortcutNotification = 'الإشعارات';
  static const shortcutAds = 'الحملات الإعلانية';
  static const shortcutTopups = 'شحن المحافظ';
  static const shortcutPoints = 'تقرير النقاط';

  static const supportQueue = 'رسائل الدعم المفتوحة';
  static const supportQueueNote = 'رسائل تحتاج متابعة';
  static const supportQueueEmpty = 'لا توجد رسائل مفتوحة الآن';

  /// A greeting for the hour of the day; a name made of digits (a phone
  /// number used as the account name) is left out.
  static String greeting(int hour, String name) {
    final hello = hour < 12 ? 'صباح الخير' : 'مساء الخير';
    final clean = name.trim();
    return clean.isEmpty || RegExp(r'^[+\d\s]+$').hasMatch(clean)
        ? hello
        : '$hello، $clean';
  }

  static String need(HomeNeed need) => switch (need) {
    HomeNeed.products => 'منتجات الشركاء',
    HomeNeed.logos => 'شعارات المتاجر',
    HomeNeed.renewals => 'طلبات التجديد',
    HomeNeed.support => 'رسائل الدعم',
  };

  static String waiting(int count, {bool more = false}) =>
      count == 0 ? 'لا شيء بالانتظار' : 'بالانتظار: $count${more ? '+' : ''}';
}
