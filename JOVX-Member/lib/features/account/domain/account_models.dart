class AccountDetails {
  final String name;
  final String phone;
  final DateTime? birthDate;
  final String avatarUrl;
  final String accountStatus;
  final DateTime? profileCreatedAt;

  final String memberNumber;
  final String planCode;
  final String planName;
  final String membershipStatus;
  final DateTime? activatedAt;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final int daysRemaining;
  final int familySlots;
  final int savingsSyp;
  final int pointsBalance;

  final String cardPublicId;
  final String cardStatus;
  final DateTime? cardExpiresAt;

  const AccountDetails({
    required this.name,
    required this.phone,
    this.birthDate,
    required this.avatarUrl,
    required this.accountStatus,
    required this.profileCreatedAt,
    required this.memberNumber,
    required this.planCode,
    required this.planName,
    required this.membershipStatus,
    required this.activatedAt,
    required this.startsAt,
    required this.expiresAt,
    required this.daysRemaining,
    required this.familySlots,
    required this.savingsSyp,
    required this.pointsBalance,
    required this.cardPublicId,
    required this.cardStatus,
    required this.cardExpiresAt,
  });

  factory AccountDetails.fromJson(Map<String, dynamic> data) {
    final profile = Map<String, dynamic>.from(
      data['profile'] as Map? ?? const {},
    );
    final membership = Map<String, dynamic>.from(
      data['membership'] as Map? ?? const {},
    );
    final user = Map<String, dynamic>.from(
      data['user'] as Map? ?? const {},
    );

    return AccountDetails(
      name: (profile['full_name'] ?? '').toString(),
      birthDate: _date(profile['birth_date'] ?? profile['date_of_birth']),
      phone: (user['phone'] ?? profile['phone'] ?? '').toString(),
      avatarUrl: (profile['avatar_url'] ?? '').toString(),
      accountStatus: (profile['account_status'] ?? '').toString(),
      profileCreatedAt: _date(profile['created_at']),
      memberNumber: (membership['member_number'] ?? '').toString(),
      planCode: (membership['plan_code'] ?? '').toString(),
      planName: (membership['plan_name_ar'] ?? '').toString(),
      membershipStatus: (membership['status'] ?? '').toString(),
      activatedAt: _date(membership['activated_at']),
      startsAt: _date(membership['starts_at']),
      expiresAt: _date(membership['expires_at']),
      daysRemaining:
          (membership['days_remaining'] as num?)?.toInt() ?? 0,
      familySlots: (membership['family_slots'] as num?)?.toInt() ?? 0,
      savingsSyp: (membership['savings_syp'] as num?)?.toInt() ?? 0,
      pointsBalance:
          (membership['points_balance'] as num?)?.toInt() ?? 0,
      cardPublicId: (
        membership['latest_card_public_id'] ??
        membership['card_public_id'] ??
        ''
      ).toString(),
      cardStatus: (
        membership['latest_card_status'] ??
        membership['card_status'] ??
        ''
      ).toString(),
      cardExpiresAt: _date(membership['latest_card_expires_at']),
    );
  }
}

class AccountDeletionRequest {
  final String id;
  final String requestRef;
  final String status;
  final String source;
  final DateTime? requestedAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  final String errorCode;

  const AccountDeletionRequest({
    required this.id,
    required this.requestRef,
    required this.status,
    required this.source,
    required this.requestedAt,
    required this.updatedAt,
    required this.completedAt,
    required this.errorCode,
  });

  bool get isPending => status == 'pending';
  bool get isProcessing => status == 'processing';
  bool get isFailed => status == 'failed';

  factory AccountDeletionRequest.fromJson(Map<String, dynamic> json) {
    return AccountDeletionRequest(
      id: (json['id'] ?? '').toString(),
      requestRef: (json['request_ref'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      requestedAt: _date(json['requested_at']),
      updatedAt: _date(json['updated_at']),
      completedAt: _date(json['completed_at']),
      errorCode: (json['error_code'] ?? '').toString(),
    );
  }
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

