/// The term of a membership as the server computes it.
enum MembershipState { active, expired, unknown }

/// Where the member's printed card stands.
enum MemberCardStatus { inStock, assigned, suspended, unknown }

/// One member in the staff list.
class MemberRow {
  const MemberRow({
    required this.id,
    required this.memberNumber,
    required this.name,
    required this.phone,
    required this.planName,
    required this.state,
    required this.claimed,
    this.expiresAt,
    this.cardStatus,
  });

  final String id, memberNumber, name, phone, planName;
  final MembershipState state;

  /// Whether the member has activated the account sold to them.
  final bool claimed;
  final DateTime? expiresAt;

  /// Null when no card is linked to the member.
  final MemberCardStatus? cardStatus;
}

/// The printed card linked to a member.
class MemberCard {
  const MemberCard({
    required this.code,
    required this.status,
    this.batchLabel = '',
    this.assignedAt,
    this.suspendedAt,
  });

  final String code, batchLabel;
  final MemberCardStatus status;
  final DateTime? assignedAt, suspendedAt;
}

/// The member file staff open from the list.
class MemberFile {
  const MemberFile({
    required this.id,
    required this.memberNumber,
    required this.name,
    required this.phone,
    required this.planName,
    required this.state,
    required this.claimed,
    this.startsAt,
    this.expiresAt,
    this.card,
  });

  final String id, memberNumber, name, phone, planName;
  final MembershipState state;
  final bool claimed;
  final DateTime? startsAt, expiresAt;
  final MemberCard? card;
}

class FamilyAccount {
  const FamilyAccount({
    required this.id,
    required this.name,
    required this.phone,
    this.createdAt,
  });

  final String id, name, phone;
  final DateTime? createdAt;
}

/// The family accounts that take a slot of the member's plan now.
class MemberFamily {
  const MemberFamily({
    required this.slots,
    required this.used,
    required this.accounts,
  });

  final int slots, used;
  final List<FamilyAccount> accounts;
}

/// Why a call was refused or failed, in the server's terms.
enum MemberDirectoryFailure {
  memberNotFound,
  cardNotActive,
  pinTooWeak,
  memberNotClaimed,
  cardNotSuspended,
  phoneTaken,
  invalidDetails,
  cardNotAvailable,
  invalidCardCode,
  invalidRecoveryCode,
  sessionEnded,
  forbidden,
  network,
  unknown,
}

class MemberDirectoryException implements Exception {
  const MemberDirectoryException(this.reason);
  final MemberDirectoryFailure reason;
  @override
  String toString() => 'MemberDirectoryException(${reason.name})';
}

/// Which members the list keeps; the server applies it to all of them.
enum MemberFilter { all, active, expired, cardSuspended }

abstract interface class MemberDirectoryRepository {
  /// Members matching [query] (name, phone or member number); the most
  /// recent ones when it is blank, narrowed by [filter]. The server caps the
  /// list.
  Future<List<MemberRow>> search(
    String query, {
    MemberFilter filter = MemberFilter.all,
  });

  Future<MemberFile> file(String memberId);

  Future<MemberFamily> family(String memberId);

  /// Gives the member a new six-digit PIN. The server clears the lockout, ends every
  /// session and retires the recovery code; only an activated account has a PIN.
  Future<void> resetPin(String memberId, String pin);

  /// Suspends the member's printed card; [reactivateCard] brings it back.
  Future<void> suspendCard(String memberId);

  Future<void> reactivateCard(String memberId);

  /// Links a newly printed card; the earlier one stops for good. A blank
  /// [recoveryCode] keeps the member's earlier recovery code.
  Future<void> replaceCard(
    String memberId, {
    required String cardCode,
    String recoveryCode = '',
  });

  /// Corrects the name and the phone the member signs in with.
  Future<void> updateIdentity(
    String memberId, {
    required String name,
    required String phone,
  });

  /// Deletes the member for good; the server erases what it holds about them.
  Future<void> delete(String memberId);
}
