import '../domain/admin_notifications.dart';

/// Arabic texts of the notification screens (Admin has no localization layer).
final class AdminNotificationsStrings {
  const AdminNotificationsStrings();

  String get inboxTitle => 'إشعارات الإدارة';
  String get inboxTooltip => 'الإشعارات';
  String get markAllRead => 'تعليم الكل كمقروء';
  String get emptyInbox => 'لا توجد إشعارات.';
  String get retry => 'إعادة المحاولة';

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
