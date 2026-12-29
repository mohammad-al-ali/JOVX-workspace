import 'jovx_l10n.dart';

/// Words of the WhatsApp contact button and of the ready message it opens
/// WhatsApp with (Arabic, RTL). The member can edit the message before
/// sending it.
abstract final class JovxWhatsappStrings {
  /// The button's label, on the product page and the partner page.
  static String get button => jovxL10n.whatsappButton;

  /// From the product page: names the product.
  static String productInquiry(String productName) =>
      jovxL10n.whatsappProductInquiry(productName);

  /// From the partner page, for a signed-in account.
  static String get memberGreeting => jovxL10n.whatsappMemberGreeting;

  /// From the partner page, for a guest: nothing is claimed about them.
  static String get guestGreeting => jovxL10n.whatsappGuestGreeting;
}
