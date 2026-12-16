import '../domain/admin_messages.dart';

/// Arabic texts of the message screen (Admin has no localization layer).
final class AdminMessagesStrings {
  const AdminMessagesStrings();

  String get title => 'إرسال رسالة';
  String get historyTitle => 'سجل الرسائل';
  String get audienceLabel => 'إلى من؟';
  String get titleField => 'عنوان الرسالة';
  String get bodyField => 'نص الرسالة';
  String get send => 'إرسال';
  String get cancel => 'إلغاء';
  String get confirm => 'تأكيد الإرسال';
  String get retry => 'إعادة المحاولة';
  String get emptyHistory => 'لا توجد رسائل مرسلة بعد.';
  String get required => 'العنوان والنص مطلوبان.';
  String get switchedOffNote =>
      'قد يكون العدد الفعلي أقل إن أوقف المدير الأعلى هذا النوع من الإشعارات.';

  String audience(MessageAudience audience) => switch (audience) {
    MessageAudience.members => 'كل الأعضاء',
    MessageAudience.partners => 'كل الشركاء',
  };

  String audienceName(MessageAudience? audience) =>
      audience == null ? '' : this.audience(audience);

  String confirmation(
    MessageAudience audience,
    int count,
    String title,
    String body,
  ) =>
      'سترسل هذه الرسالة إلى ${this.audience(audience)} ($count).\n\n$title\n$body\n\n$switchedOffNote';

  String sent(int recipients) => recipients == 0
      ? 'لم تصل الرسالة إلى أحد: هذا النوع من الإشعارات موقوف.'
      : 'تم إرسال الرسالة إلى $recipients.';

  String recipientsOf(int count) => 'وصلت إلى $count';

  String failure(AdminMessagesFailure reason) => switch (reason) {
    AdminMessagesFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    AdminMessagesFailure.forbidden => 'ليست لديك صلاحية إرسال الرسائل.',
    AdminMessagesFailure.invalid => 'تعذر قبول الرسالة. تحقق من العنوان والنص.',
    AdminMessagesFailure.network =>
      'تعذر الاتصال بالخادم. إن أعدت الإرسال فلن تصل الرسالة مرتين.',
    AdminMessagesFailure.unknown =>
      'تعذر إكمال العملية. إن أعدت الإرسال فلن تصل الرسالة مرتين.',
  };

  String loadFailure(AdminMessagesFailure reason) => switch (reason) {
    AdminMessagesFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    AdminMessagesFailure.forbidden => 'ليست لديك صلاحية عرض الرسائل.',
    AdminMessagesFailure.network =>
      'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    _ => 'تعذر تحميل السجل. حاول مجددًا.',
  };
}
