/// Words of the WhatsApp contact button and of the ready message it opens
/// WhatsApp with (Arabic, RTL). The member can edit the message before
/// sending it.
abstract final class JovxWhatsappStrings {
  /// The button's label, on the product page and the partner page.
  static const button = 'واتساب';

  /// From the product page: names the product.
  static String productInquiry(String productName) =>
      'مرحباً، أستفسر عن المنتج: $productName — من تطبيق JOVX';

  /// From the partner page, for a signed-in account.
  static const memberGreeting = 'مرحباً، أنا عضو في JOVX';

  /// From the partner page, for a guest: nothing is claimed about them.
  static const guestGreeting = 'مرحباً، أتواصل معكم عبر تطبيق JOVX';
}
