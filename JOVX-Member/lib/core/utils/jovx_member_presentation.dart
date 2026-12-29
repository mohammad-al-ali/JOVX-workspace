import '../localization/jovx_l10n.dart';

enum JovxMembershipState {
  active,
  expiringSoon,
  expired,
  suspended,
  inactive,
}

abstract final class JovxMemberPresentation {
  static const int expiringSoonDays = 30;

  static String memberNumber(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '—';
    // `JVX-######` is the existing backend/public membership convention.
    // Only normalize case/whitespace; never rewrite the identifier itself.
    return value.toUpperCase();
  }

  static final _syrianMobile = RegExp(r'^\+963(\d{3})(\d{3})(\d{3})$');

  /// A stored phone (`+963987654321`) spaced for reading: `+963 987 654 321`
  /// (owner decision 2026-12-15: the international form everywhere). Display
  /// only: the server alone decides what a typed number means, and anything
  /// that is not a Syrian mobile in that form is shown as it is stored.
  static String phone(String raw) {
    final value = raw.trim();
    final match = _syrianMobile.firstMatch(value);
    if (match == null) return value;
    return '+963 ${match[1]} ${match[2]} ${match[3]}';
  }

  static int daysRemaining({
    required DateTime? expiresAt,
    int fallback = 0,
    DateTime? now,
  }) {
    final expiry = expiresAt;
    if (expiry == null) return fallback < 0 ? 0 : fallback;
    final current = now ?? DateTime.now();
    final remainingMs = expiry.difference(current).inMilliseconds;
    if (remainingMs <= 0) return 0;
    return (remainingMs + Duration.millisecondsPerDay - 1) ~/
        Duration.millisecondsPerDay;
  }

  static JovxMembershipState state({
    required String status,
    required DateTime? expiresAt,
    int fallbackDays = 0,
    DateTime? now,
  }) {
    final normalized = status.trim().toLowerCase();
    if (normalized == 'suspended') return JovxMembershipState.suspended;
    if (normalized == 'expired') return JovxMembershipState.expired;
    if (normalized == 'inactive' || normalized == 'cancelled' || normalized == 'canceled') {
      return JovxMembershipState.inactive;
    }

    final days = daysRemaining(
      expiresAt: expiresAt,
      fallback: fallbackDays,
      now: now,
    );
    if (expiresAt != null && days <= 0) return JovxMembershipState.expired;
    final hasExpirySignal = expiresAt != null || fallbackDays > 0;
    if (normalized == 'active' &&
        hasExpirySignal &&
        days <= expiringSoonDays) {
      return JovxMembershipState.expiringSoon;
    }
    return normalized == 'active'
        ? JovxMembershipState.active
        : JovxMembershipState.inactive;
  }

  static String stateLabel(JovxMembershipState state) => switch (state) {
        JovxMembershipState.active => jovxL10n.membershipStateActive,
        JovxMembershipState.expiringSoon => jovxL10n.membershipStateExpiringSoon,
        JovxMembershipState.expired => jovxL10n.membershipStateExpired,
        JovxMembershipState.suspended => jovxL10n.membershipStateSuspended,
        JovxMembershipState.inactive => jovxL10n.membershipStateInactive,
      };
}
