/// A partner's place in the listings (owner decisions 2026-12-01). The server
/// owns every rule: who may grant, the allowed expiry window, when a tier ends.
enum PartnerTierLevel {
  gold('GOLD', 'ذهبي'),
  silver('SILVER', 'فضي'),
  bronze('BRONZE', 'برونزي'),
  regular('REGULAR', 'عادي');

  final String wire;
  final String label;
  const PartnerTierLevel(this.wire, this.label);

  static PartnerTierLevel parse(String? value) => values.firstWhere(
    (tier) => tier.wire == value,
    orElse: () => PartnerTierLevel.regular,
  );

  bool get featured => this != PartnerTierLevel.regular;
}

/// One partner as the tier screen shows it.
class TierPartner {
  final String id;
  final String name;
  final int storeCount;
  final PartnerTierLevel tier;

  /// The last day the tier is in force (Damascus); null for a regular partner.
  final DateTime? expiresOn;
  final bool terminated;

  const TierPartner({
    required this.id,
    required this.name,
    required this.tier,
    this.storeCount = 0,
    this.expiresOn,
    this.terminated = false,
  });
}

/// Why a tier change was refused, in the server's terms.
enum TierChangeFailure {
  invalidExpiry,
  partnerNotFound,
  partnerTerminated,
  forbidden,
  network,
  unknown,
}

final class TierChangeException implements Exception {
  final TierChangeFailure reason;
  const TierChangeException(this.reason);
}

abstract interface class PartnerTierRepository {
  /// Every partner with its current tier, in no particular order.
  Future<List<TierPartner>> partners();

  /// Gives [tier] until [expiresOn] (its last day), or makes the partner
  /// regular when [tier] is [PartnerTierLevel.regular] (no date).
  Future<void> setTier(
    String partnerId,
    PartnerTierLevel tier, {
    DateTime? expiresOn,
  });
}
