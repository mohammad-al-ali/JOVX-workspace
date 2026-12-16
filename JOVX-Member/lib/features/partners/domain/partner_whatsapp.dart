import '../../../core/localization/jovx_whatsapp_strings.dart';
import 'partner_directory.dart';

/// The WhatsApp link for [phone] with [message] ready in the chat:
/// `https://wa.me/<digits>?text=<message>`. [phone] is a partner's contact
/// number (E.164, `+963944123456`); only its digits go in the link. Null when
/// it has no digit, so there is nothing to open.
///
/// The link carries the number and the message and nothing else: nothing
/// about the member (no name, phone, position or member number).
Uri? whatsappUri(String phone, String message) {
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return Uri.parse(
    'https://wa.me/$digits?text=${Uri.encodeComponent(message)}',
  );
}

/// The ready message from a product's page.
String productWhatsappMessage(String productName) =>
    JovxWhatsappStrings.productInquiry(productName.trim());

/// The ready message from a partner's page. Only a signed-in account is a
/// member of JOVX; a guest gets a greeting that claims nothing.
String partnerWhatsappMessage({required bool signedIn}) => signedIn
    ? JovxWhatsappStrings.memberGreeting
    : JovxWhatsappStrings.guestGreeting;

/// The WhatsApp phone of a partner, read from any of its loaded [stores]: the
/// server puts the partner's own contact phone on every one of its stores, so
/// the first one that has it is the number. Null when none has it: no
/// WhatsApp button.
String? partnerWhatsappPhone(List<DirectoryStore> stores) {
  for (final store in stores) {
    if (whatsappUri(store.whatsappPhone, '') != null) return store.whatsappPhone;
  }
  return null;
}
