import '../../core/localization/jovx_renewal_strings.dart';
import '../member/data/member_repository.dart';

/// The WhatsApp link that opens a chat with the staff member who renews,
/// with the member's details already typed (owner decision 2026-12-13).
abstract final class RenewalWhatsAppMessage {
  static const _missing = '—';

  static String text(MemberSnapshot? member) {
    String value(String? raw) => (raw ?? '').trim().isEmpty ? _missing : raw!.trim();
    final expires = member?.expiresAt?.toLocal();
    return JovxRenewalStrings.message(
      name: value(member?.name),
      memberNumber: value(member?.memberNumber),
      phone: value(member?.phone),
      expiresAt: expires == null ? _missing : '${expires.day}/${expires.month}/${expires.year}',
    );
  }

  /// Null when [staffPhone] has no digits.
  static Uri? link(String staffPhone, MemberSnapshot? member) {
    final digits = staffPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return Uri.https('wa.me', '/$digits', {'text': text(member)});
  }
}
