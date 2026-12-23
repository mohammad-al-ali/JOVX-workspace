import '../../../core/localization/jovx_partner_wallet_strings.dart';

/// The WhatsApp chat a partner is sent to after asking for a top-up (owner decision
/// 2026-12-20): payment happens outside the system, the administration agrees with the
/// partner there and then tops the wallet up itself.
abstract final class PartnerTopupWhatsApp {
  static String message({required String partnerName, required int points}) =>
      JovxPartnerWalletStrings.topupMessage(partnerName, points);

  /// Null when [adminPhone] has no digits (administration has set no number yet).
  static Uri? link(String? adminPhone, {required String partnerName, required int points}) {
    final digits = (adminPhone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return Uri.https('wa.me', '/$digits', {'text': message(partnerName: partnerName, points: points)});
  }
}
