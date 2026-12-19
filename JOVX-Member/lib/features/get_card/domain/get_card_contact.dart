import '../../../core/localization/jovx_get_card_strings.dart';

/// Where «احصل على البطاقة» finds the staff WhatsApp number.
abstract interface class CardContactRepository {
  /// The number, or null while administration has set none.
  Future<String?> whatsappPhone();
}

/// The WhatsApp link «احصل على البطاقة» opens: a chat with the staff and the
/// question already typed (owner decision 2026-12-19).
abstract final class GetCardWhatsApp {
  static String message({required bool family}) => family
      ? JovxGetCardStrings.familyMessage
      : JovxGetCardStrings.visitorMessage;

  /// Null when [staffPhone] has no digits.
  static Uri? link(String staffPhone, {required bool family}) {
    final digits = staffPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return Uri.https('wa.me', '/$digits', {'text': message(family: family)});
  }
}
