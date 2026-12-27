import '../domain/card_stock.dart';

/// Texts of the printed-card stock (Arabic, RTL).
abstract final class CardStrings {
  static const searchLabel = 'ابحث برمز البطاقة أو الدفعة';
  static const clearSearch = 'مسح البحث';
  static const all = 'الكل';
  static const addByScan = 'إضافة بطاقة بالمسح';
  static const addByHand = 'إدخال رمز البطاقة يدويًا';
  static const stockNote =
      'تُسجَّل البطاقات المطبوعة هنا في المخزون، ثم تُباع للعضو من «بيع عضوية ببطاقة مطبوعة».';
  static const retry = 'إعادة المحاولة';
  static const empty = 'لا توجد بطاقات ضمن هذه التصفية';
  static const newestOnly =
      'تُعرض أحدث البطاقات فقط. استخدم البحث للوصول إلى بطاقة أخرى.';

  static String status(CardStatus status) => switch (status) {
    CardStatus.inStock => 'جاهزة',
    CardStatus.assigned => 'مباعة',
    CardStatus.suspended => 'موقوفة',
    CardStatus.unknown => 'غير معروفة',
  };

  static String counted(String label, int? count) =>
      count == null ? label : '$label ($count)';

  static String batch(String label) => 'الدفعة: $label';
  static String registeredAt(String date) => 'سُجّلت: $date';
  static String assignedAt(String date) => 'بيعت: $date';
  static String suspendedAt(String date) => 'أوقفت: $date';

  // Registering a card.
  static const entryTitle = 'تسجيل بطاقة في المخزون';
  static const entryCode = 'رمز البطاقة المطبوع';
  static const entryBatch = 'اسم الدفعة';
  static const entryBatchHelp = 'تُحفظ البطاقة تحت هذا الاسم ويمكن البحث به.';
  static const back = 'رجوع';
  static const entrySubmit = 'تسجيل البطاقة';

  static String registered(CardRegistration outcome) => switch (outcome) {
    CardRegistration.added => 'تم تسجيل البطاقة في المخزون.',
    CardRegistration.alreadyRegistered => 'البطاقة مسجّلة مسبقًا.',
    CardRegistration.invalid =>
      'رمز البطاقة غير صالح. امسح البطاقة من جديد أو اكتب الرمز كما هو مطبوع.',
  };

  static String loadFailure(CardStockFailure reason) =>
      _shared(reason) ?? 'تعذر تحميل البطاقات.';

  static String registrationFailure(CardStockFailure reason) =>
      switch (reason) {
        CardStockFailure.invalidRequest =>
          'البيانات المدخلة غير صالحة. راجع رمز البطاقة واسم الدفعة.',
        CardStockFailure.network =>
          'تعذر الاتصال بالخادم. أعد المحاولة؛ البطاقة نفسها لا تُضاف مرتين.',
        _ =>
          _shared(reason) ??
              'تعذر تأكيد التسجيل. أعد المحاولة؛ البطاقة نفسها لا تُضاف مرتين.',
      };

  static String? _shared(CardStockFailure reason) => switch (reason) {
    CardStockFailure.network =>
      'تعذر الاتصال بالخادم. تحقق من الاتصال ثم أعد المحاولة.',
    CardStockFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    CardStockFailure.forbidden => 'ليست لديك صلاحية إدارة البطاقات.',
    CardStockFailure.invalidRequest || CardStockFailure.unknown => null,
  };
}
