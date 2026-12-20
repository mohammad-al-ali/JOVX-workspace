/// A sign-in account the card holder created for a family member.
final class FamilyAccount {
  const FamilyAccount({
    required this.id,
    required this.name,
    required this.phone,
    this.createdAt,
    this.pointsEarned,
  });

  final String id;
  final String name;
  final String phone;
  final DateTime? createdAt;

  /// The points this account's own purchases produced for the holder; null when the server does not say.
  final int? pointsEarned;
}

/// The holder's accounts against the seats of the current plan.
final class FamilyOverview {
  const FamilyOverview({required this.slots, required this.used, required this.accounts});

  final int slots;
  final int used;
  final List<FamilyAccount> accounts;

  bool get full => slots > 0 && used >= slots;
}

/// The household's savings and points. The balance of a family account is the holder's.
final class FamilyWallet {
  const FamilyWallet({required this.familySavings, required this.personalSavings, required this.points});

  final int familySavings;
  final int personalSavings;

  /// Null when the balance could not be read.
  final int? points;
}

/// Family data of the card holder, who manages the accounts. Failures are `JovxApiException`s carrying the server's code.
abstract interface class FamilyRepository {
  /// The holder's accounts and seats.
  Future<FamilyOverview> loadOverview();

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
