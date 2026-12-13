import '../domain/renewal_request.dart';

/// Texts of the renewal review (Arabic, RTL).
abstract final class RenewalRequestStrings {
  static const title = 'طلبات تجديد العضوية';
  static const memberTitle = 'تجديد هذا العضو';
  static const refresh = 'تحديث';
  static const intro = 'التجديد يضيف مدة مدفوعة. فك الإيقاف إجراء منفصل لا يضيف أيامًا.';
  static const pending = 'معلّقة';
  static const approved = 'معتمدة';
  static const rejected = 'مرفوضة';
  static const empty = 'لا توجد طلبات تجديد في هذه الحالة.';
  static const loadFailed = 'تعذر تحميل طلبات التجديد. حدّث الصفحة قبل اتخاذ إجراء.';
  static const loadMore = 'تحميل المزيد';
  static const approve = 'تحصيل وتجديد';
  static const reject = 'رفض';
  static const approveTitle = 'اعتماد التجديد';
  static const rejectTitle = 'رفض طلب التجديد';
  static const keepsDays = 'تُضاف المدة مع حفظ الأيام المتبقية ورقم العضوية.';
  static const paidConfirm = 'أؤكد تحصيل قيمة التجديد كاملة';
  static const method = 'طريقة التحصيل';
  static const reference = 'مرجع التحصيل (اختياري)';
  static const reason = 'سبب الرفض';
  static const back = 'رجوع';
  static const confirmApprove = 'تأكيد التحصيل والتجديد';
  static const confirmReject = 'رفض الطلب';
  static const approvedDone = 'تم اعتماد التجديد.';
  static const rejectedDone = 'تم رفض الطلب.';

  static String methodName(RenewalPaymentMethod method) => switch (method) {
        RenewalPaymentMethod.cash => 'نقدًا',
        RenewalPaymentMethod.transfer => 'تحويل',
        RenewalPaymentMethod.other => 'أخرى',
      };
  static String months(int count) => count == 1 ? 'شهر واحد' : count == 2 ? 'شهران' : '$count أشهر';
  static String plan(String name, int months) => 'الخطة: $name · ${RenewalRequestStrings.months(months)}';
  static String price(String amount) => 'القيمة: $amount';
  static String previousEnd(String date) => 'الانتهاء قبل الطلب: $date';
  static String previewEnd(String date) => 'الانتهاء المتوقع عند الاعتماد: $date';
  static String approvedEnd(String date) => 'الانتهاء المعتمد: $date';
  static String reasonLine(String note) => 'سبب الرفض: $note';
  static String collected(String method, String note) =>
      note.isEmpty ? 'التحصيل: $method' : 'التحصيل: $method · $note';
  static String reviewer(String name) => 'بواسطة: $name';

  static String error(String code) => switch (code) {
        'NETWORK_UNAVAILABLE' => 'لا يوجد اتصال. تحقق من الشبكة ثم حدّث الطلبات.',
        'FORBIDDEN' => 'لا تملك صلاحية مراجعة طلبات التجديد.',
        'RENEWAL_REQUEST_CLOSED' => 'تمت مراجعة هذا الطلب مسبقًا. حدّث القائمة.',
        'RENEWAL_REQUEST_NOT_FOUND' => 'الطلب غير موجود. حدّث القائمة.',
        'PLAN_UNAVAILABLE' || 'PLAN_NOT_FOUND' => 'خطة العضوية غير متاحة حاليًا.',
        'MEMBER_NOT_FOUND' => 'لا يمكن تجديد هذه العضوية بحالتها الحالية.',
        'REASON_REQUIRED' => 'اكتب سبب الرفض (3 أحرف على الأقل).',
        _ => 'تعذر تأكيد النتيجة. حدّث الطلبات قبل إعادة المحاولة.',
      };
}
