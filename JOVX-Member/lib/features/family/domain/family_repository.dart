/// A sign-in account the card holder created for a family member.
final class FamilyAccount {
  const FamilyAccount({required this.id, required this.name, required this.phone, this.createdAt});

  final String id;
  final String name;
  final String phone;
  final DateTime? createdAt;
}

/// The holder's accounts against the seats of the current plan.
final class FamilyOverview {
  const FamilyOverview({required this.slots, required this.used, required this.accounts});

  final int slots;
  final int used;
  final List<FamilyAccount> accounts;

  bool get full => slots > 0 && used >= slots;
}

/// What a family account sees about itself and the membership it uses.
final class FamilyProfile {
  const FamilyProfile({
    required this.name,
    required this.holderName,
    required this.holderMemberNumber,
    required this.planName,
    required this.expired,
    required this.daysRemaining,
    required this.canShowQr,
    this.expiresAt,
  });

  final String name;
  final String holderName;
  final String holderMemberNumber;
  final String planName;
  final DateTime? expiresAt;

  /// The holder's term has ended.
  final bool expired;
  final int daysRemaining;
  final bool canShowQr;
}

/// The household's savings and points. The balance of a family account is the holder's.
final class FamilyWallet {
  const FamilyWallet({required this.familySavings, required this.personalSavings, required this.points});

  final int familySavings;
  final int personalSavings;

  /// Null when the balance could not be read.
  final int? points;
}

/// Family data of the signed-in member. The holder manages accounts; a family
/// account only reads. Failures are `JovxApiException`s carrying the server's code.
abstract interface class FamilyRepository {
  /// The holder's accounts and seats.
  Future<FamilyOverview> loadOverview();

  /// The signed-in family account's own page.
  Future<FamilyProfile> loadProfile();

  /// Household and personal savings plus the points balance.
  Future<FamilyWallet> loadWallet();

  /// [requestId] stays the same while the form is the same, so a retry returns the first account.
  Future<FamilyAccount> create({
    required String requestId,
    required String name,
    required String phone,
    required String pin,
  });

  Future<void> resetPin(String accountId, String pin);

  Future<void> remove(String accountId);
}
