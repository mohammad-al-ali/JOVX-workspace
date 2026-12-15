import '../../../core/localization/jovx_whatsapp_strings.dart';
import 'partner_directory.dart';

/// The WhatsApp link for [phone] with [message] ready in the chat:
/// `https://wa.me/<digits>?text=<message>`. [phone] is a store's contact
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

/// The store whose WhatsApp phone a partner's page uses: among the stores that
/// have one, the nearest by the server's distance; when none of them has a
/// distance, the first. Null when no store has a WhatsApp phone: the partner's
/// page then has no WhatsApp button, whatever the old catalog says.
DirectoryStore? storeForWhatsapp(List<DirectoryStore> stores) {
  DirectoryStore? best;
  for (final store in stores) {
    if (whatsappUri(store.whatsappPhone, '') == null) continue;
    if (best == null) {
      best = store;
      continue;
    }
    final distance = store.distanceMeters, bestDistance = best.distanceMeters;
    if (distance != null && (bestDistance == null || distance < bestDistance)) {
      best = store;
    }
  }
  return best;
}
