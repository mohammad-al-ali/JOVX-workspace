/// Texts of renewal over WhatsApp (owner decision 2026-12-13), Arabic (RTL).
abstract final class JovxRenewalStrings {
  static const contactOnWhatsApp = 'تواصل عبر واتساب';
  static String whatsAppUnavailable(String phone) =>
      'تعذر فتح واتساب. تواصل مع موظف التجديد على الرقم $phone';

  /// The ready message the member sends to the staff member who renews.
  static String message({
    required String name,
    required String memberNumber,
    required String phone,
    required String expiresAt,
  }) =>
      'مرحباً، أرغب بتجديد عضويتي في JOVX.\n'
      'الاسم: $name\n'
      'رقم العضوية: $memberNumber\n'
      'رقم الهاتف: $phone\n'
      'تاريخ انتهاء العضوية: $expiresAt';
}
