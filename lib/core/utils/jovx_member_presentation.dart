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
        JovxMembershipState.active => 'فعالة',
        JovxMembershipState.expiringSoon => 'تنتهي قريباً',
        JovxMembershipState.expired => 'منتهية',
        JovxMembershipState.suspended => 'موقوفة',
        JovxMembershipState.inactive => 'غير فعالة',
      };
}
