import '../domain/product_review.dart';

/// Arabic texts of the partner product review (Admin is Arabic-only).
abstract final class ProductReviewStrings {
  static const entry = 'مراجعة منتجات الشركاء';
  static const title = 'مراجعة منتجات الشركاء';
  static const retry = 'إعادة المحاولة';
  static const filterTitle = 'تصفية المنتجات';
  static const approve = 'موافقة';
  static const reject = 'رفض';
  static const hide = 'إخفاء';
  static const cancel = 'رجوع';

  static const approveTitle = 'الموافقة على المنتج';
  static const rejectTitle = 'رفض المنتج';
  static const hideTitle = 'إخفاء المنتج';
  static const confirmApprove = 'تأكيد الموافقة';
  static const confirmReject = 'تأكيد الرفض';
  static const confirmHide = 'تأكيد الإخفاء';
  static const reasonLabel = 'السبب (يصل إلى الشريك)';
  static const reasonRequired = 'اكتب السبب.';

  static const approved = 'تمت الموافقة على المنتج.';
  static const rejected = 'تم رفض المنتج.';
  static const hidden = 'تم إخفاء المنتج.';

  static const unnamed = 'منتج بلا اسم';
  static const unknownStatus = 'حالة غير معروفة';
  static const noImage = 'لا توجد صورة';
  static const imageFailed = 'تعذر عرض الصورة';
  static const visible = 'ظاهر للأعضاء';
  static const notVisible = 'غير ظاهر للأعضاء';
  static const unpublished = 'أوقف الشريك عرض المنتج';
  static const untrackedStock = 'المخزون: بدون تتبّع';

  static String status(ProductReviewStatus? value) => switch (value) {
    ProductReviewStatus.pending => 'بانتظار المراجعة',
    ProductReviewStatus.approved => 'مقبول',
    ProductReviewStatus.rejected => 'مرفوض',
    ProductReviewStatus.hidden => 'مخفي',
    null => unknownStatus,
  };

  static String empty(ProductReviewStatus value) => switch (value) {
    ProductReviewStatus.pending => 'لا توجد منتجات بانتظار المراجعة.',
    ProductReviewStatus.approved => 'لا توجد منتجات مقبولة.',
    ProductReviewStatus.rejected => 'لا توجد منتجات مرفوضة.',
    ProductReviewStatus.hidden => 'لا توجد منتجات مخفية.',
  };

  static String approveBody(String name) =>
      '«$name»\nبعد الموافقة يصبح المنتج مقبولاً للعرض على الأعضاء.';
  static String rejectBody(String name) => '«$name»\nلن يُعرض المنتج على الأعضاء.';
  static String hideBody(String name) => '«$name»\nسيختفي المنتج عن الأعضاء.';

  static String store(String name) => 'المتجر: $name';
  static String category(String name) => 'التصنيف: $name';
  static String money(String amount, String currency) => '$amount ${currency == 'SYP' ? 'ل.س' : currency}';
  static String price(String money) => 'السعر: $money';
  static String memberPrice(String money, {required bool custom}) =>
      'سعر العضو: $money${custom ? ' (حدده الشريك)' : ' (تلقائي)'}';
  static String points(String points) => 'النقاط: $points';
  static String memberPoints(String points) => 'يكسب العضو مع رتبة الشريك: $points';
  static String stock(String quantity) => 'المخزون: $quantity';
  static String reason(String text) => 'السبب: $text';
  static String updatedAt(String when) => 'آخر تعديل: $when';

  static String loadFailure(ProductReviewFailure failure) => switch (failure) {
    ProductReviewFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    ProductReviewFailure.forbidden => 'ليست لديك صلاحية مراجعة المنتجات.',
    ProductReviewFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    _ => 'تعذر تحميل المنتجات. حاول مجددًا.',
  };

  static String decideFailure(ProductReviewFailure failure) => switch (failure) {
    ProductReviewFailure.notPending => 'هذا المنتج ليس بانتظار المراجعة. حُدّثت القائمة.',
    ProductReviewFailure.notApproved => 'لا يمكن إخفاء منتج غير مقبول. حُدّثت القائمة.',
    ProductReviewFailure.notFound => 'لم يعد المنتج موجودًا. حُدّثت القائمة.',
    ProductReviewFailure.reasonRequired => reasonRequired,
    ProductReviewFailure.invalidReason => 'السبب غير صالح (حتى $productReviewReasonMax حرفًا).',
    ProductReviewFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    ProductReviewFailure.forbidden => 'ليست لديك صلاحية مراجعة المنتجات.',
    ProductReviewFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    ProductReviewFailure.unknown => 'تعذر تنفيذ القرار. حاول مجددًا.',
  };
}
