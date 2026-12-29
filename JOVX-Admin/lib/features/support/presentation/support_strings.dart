import '../domain/support.dart';

/// Arabic texts of customer service. Admin is Arabic-only and has no localization layer,
/// so the feature keeps its texts here instead of inline in widgets.
final class SupportStrings {
  const SupportStrings();

  String get title => 'خدمة العملاء';
  String get ticketTitle => 'تذكرة دعم';
  String get filterAll => 'الكل';
  String get empty => 'لا توجد رسائل دعم';
  String get unknownMember => 'عضو';
  String get partner => 'شريك';

  /// How a ticket names its owner; a partner is told apart from the members.
  String owner(SupportMember member) => member.partner
      ? [partner, member.name].whereType<String>().join(' · ')
      : member.name ?? unknownMember;
  String get retry => 'إعادة المحاولة';
  String get close => 'إغلاق';
  String get reopen => 'إعادة فتح';
  String get replyHint => 'اكتب الرد...';
  String get send => 'إرسال';
  String get olderMessagesHidden => 'تظهر آخر 100 رسالة فقط.';
  String get closedNotice => 'التذكرة مغلقة. أعد فتحها للرد.';

  String status(SupportTicketStatus status) => switch (status) {
    SupportTicketStatus.waitingSupport => 'بانتظار الدعم',
    SupportTicketStatus.waitingMember => 'بانتظار رد العميل',
    SupportTicketStatus.closed => 'مغلقة',
  };

  String failure(SupportFailureKind kind) => switch (kind) {
    SupportFailureKind.ticketNotFound => 'لم تعد هذه التذكرة موجودة.',
    SupportFailureKind.ticketClosed => 'التذكرة مغلقة. أعد فتحها للرد.',
    SupportFailureKind.ticketLimitReached => 'لدى صاحبها 3 تذاكر مفتوحة؛ لا يمكن إعادة فتح هذه الآن.',
    SupportFailureKind.invalidMessage => 'نص الرد غير صالح.',
    SupportFailureKind.invalid => 'الطلب غير صالح.',
    SupportFailureKind.unauthenticated => 'انتهت الجلسة. سجّل الدخول مرة أخرى.',
    SupportFailureKind.forbidden => 'لا تملك صلاحية خدمة العملاء.',
    SupportFailureKind.network => 'تعذر الاتصال. حاول مرة أخرى.',
    SupportFailureKind.unknown => 'حدث خطأ غير متوقع. حاول مرة أخرى.',
  };
}
