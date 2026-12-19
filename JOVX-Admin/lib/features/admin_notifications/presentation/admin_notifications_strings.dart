import '../domain/admin_notifications.dart';

/// Arabic texts of the notification screens (Admin has no localization layer).
final class AdminNotificationsStrings {
  const AdminNotificationsStrings();

  String get screenTitle => 'الإشعارات';
  String get inboxTooltip => 'الإشعارات';
  String get markAllRead => 'قراءة الكل';
  String get emptyInbox => 'لا توجد إشعارات.';
  String get retry => 'إعادة المحاولة';
  String get moreMenuTooltip => 'المزيد';
  String get refresh => 'تحديث';

  String get tabInbox => 'الوارد';
  String get tabSent => 'المرسَل';
  String get composeButton => 'إرسال رسالة';

  /// The inbox tab label; the unread count shows only when there is one.
  String inboxTab(int unread) => unread > 0 ? '$tabInbox ($unread)' : tabInbox;

  String get sectionNeedsAction => 'تحتاج إجراء';
  String get sectionToday => 'اليوم';
  String get sectionYesterday => 'أمس';
  String get sectionOlder => 'أقدم';

  /// Short age of a notice: minutes and hours on the same day, the date after that.
  String relativeTime(DateTime when, DateTime now) {
    final age = now.difference(when);
    if (age.inMinutes < 1) return 'الآن';
    if (age.inMinutes < 60) return 'قبل ${age.inMinutes} د';
    if (age.inHours < 24) return 'قبل ${age.inHours} س';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${when.year}-${two(when.month)}-${two(when.day)}';
  }

  String get statsTitle => 'إحصاءات الإرسال';
  String get statsTooltip => 'إحصاءات الإرسال';
  String get sent => 'أُرسل';
  String get pending => 'بانتظار الإرسال';
  String get skipped => 'تخطّاه النظام';
  String get failed => 'تعذّر إرساله';
  String get opened => 'فُتح';
  String get clicked => 'نُقر عليه';
  String get destinationOpened => 'وصل إلى الصفحة';
  String get deliverySection => 'الإرسال';
  String get engagementSection => 'تفاعل المستلمين';

  String get switchesTitle => 'تشغيل أنواع الإشعارات';
  String get switchesTooltip => 'تشغيل وإيقاف الأنواع';
  String get switchesNote =>
      'إيقاف نوع يمنع إرساله لكل المستلمين. هذا الإعداد للمدير الأعلى فقط.';

  String audience(SwitchAudience audience) => switch (audience) {
    SwitchAudience.member => 'إشعارات الأعضاء',
    SwitchAudience.partner => 'إشعارات الشركاء',
    SwitchAudience.admin => 'إشعارات الإدارة',
    SwitchAudience.other => 'أخرى',
  };

  /// The Arabic name of a kind, or the code itself for one this app does not know yet.
  String kind(String kind) => switch (kind) {
    'SALE_RECEIPT' => 'إيصال عملية شراء',
    'SALE_CANCEL_REQUESTED' => 'طلب إلغاء عملية',
    'SALE_CANCEL_RESULT' => 'نتيجة طلب الإلغاء',
    'LOW_BALANCE' => 'انخفاض الرصيد',
    'WALLET_REQUEST_RESULT' => 'نتيجة طلب المحفظة',
    'PRODUCT_REVIEWED' => 'مراجعة منتج',
    'ADMIN_MESSAGE' => 'رسالة من الإدارة',
    'MEMBERSHIP_RENEWED' => 'تجديد العضوية',
    'MEMBERSHIP_EXPIRING' => 'قرب انتهاء العضوية',
    'FAMILY_ACCOUNT_REMOVED' => 'إزالة حساب من العائلة',
    'MEMBER_MESSAGE' => 'رسالة من الشريك للعضو',
    'SUPPORT_REPLY' => 'رد الدعم',
    'PARTNER_RATED' => 'تقييم جديد للشريك',
    'OFFLINE_DEVICE_ENROLLED' => 'تسجيل جهاز للعمل دون اتصال',
    'ADMIN_SUPPORT_MESSAGE' => 'رسالة دعم جديدة من عضو',
    'ADMIN_PARTNER_PENDING' => 'شريك جديد بانتظار التفعيل',
    'ADMIN_DELETION_REQUESTED' => 'طلب حذف حساب',
    'ADMIN_RENEWAL_REQUESTED' => 'طلب تجديد عضوية',
    _ => kind,
  };

  String failure(AdminNotificationsFailure failure) => switch (failure) {
    AdminNotificationsFailure.network => 'تعذر الاتصال بالشبكة.',
    AdminNotificationsFailure.sessionEnded =>
      'انتهت الجلسة. سجّل الدخول من جديد.',
    AdminNotificationsFailure.forbidden => 'لا تملك صلاحية لهذا الإجراء.',
    AdminNotificationsFailure.invalid => 'تعذر تنفيذ الطلب.',
    AdminNotificationsFailure.unknown => 'حدث خطأ. حاول مرة أخرى.',
  };
}
