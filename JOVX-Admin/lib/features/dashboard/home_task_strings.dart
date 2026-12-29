import 'home_needs_controller.dart';

/// Labels of the home task cards.
abstract final class HomeTaskStrings {
  static const membersAndFamilies = 'مراجعة بيانات الأعضاء وبطاقاتهم وأفراد العائلة';

  static const needsTitle = 'يحتاج قرارك';
  static const counting = 'جارٍ التحميل…';
  static const countFailed = 'تعذر التحديث';

  static const supportQueue = 'رسائل الدعم المفتوحة';
  static const supportQueueNote = 'رسائل تحتاج متابعة';
  static const supportQueueEmpty = 'لا توجد رسائل مفتوحة الآن';

  static String need(HomeNeed need) => switch (need) {
    HomeNeed.products => 'منتجات الشركاء',
    HomeNeed.logos => 'شعارات المتاجر',
    HomeNeed.renewals => 'طلبات التجديد',
    HomeNeed.walletTopups => 'طلبات شحن المحافظ',
    HomeNeed.walletRefunds => 'طلبات استرجاع النقاط',
    HomeNeed.support => 'رسائل الدعم',
  };

  static String waiting(int count, {bool more = false}) =>
      count == 0 ? 'لا شيء بالانتظار' : 'بالانتظار: $count${more ? '+' : ''}';
}
