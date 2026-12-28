import '../../../core/localization/jovx_l10n.dart';

class DailyReward {
  final String name;
  final String type;
  final int points;
  final String rarity;
  final String imageUrl;
  final String description;

  const DailyReward({
    required this.name,
    required this.type,
    required this.points,
    required this.rarity,
    required this.imageUrl,
    required this.description,
  });

  factory DailyReward.fromJson(Map<String, dynamic> json) => DailyReward(
    name: (json['name'] ?? jovxL10n.rewardDefaultTitle).toString(),
    type: (json['type'] ?? 'gift').toString(),
    points: (json['points'] as num?)?.toInt() ?? 0,
    rarity: (json['rarity'] ?? 'common').toString(),
    imageUrl: (json['image_url'] ?? '').toString(),
    description: (json['description'] ?? '').toString(),
  );
}

class DailyRewardClaim {
  final String id;
  final String status;
  final DailyReward reward;

  const DailyRewardClaim({
    required this.id,
    required this.status,
    required this.reward,
  });

  bool get revealed => status == 'revealed';
  bool get expired => status == 'expired';

  factory DailyRewardClaim.fromJson(Map<String, dynamic> json) =>
      DailyRewardClaim(
        id: (json['id'] ?? '').toString(),
        status: (json['status'] ?? 'reserved').toString(),
        reward: DailyReward.fromJson(
          Map<String, dynamic>.from(json['reward'] as Map? ?? const {}),
        ),
      );
}

class DailyRewardStatus {
  final bool eligible;
  final bool programEnabled;
  final bool available;
  final bool alreadyPlayed;
  final String reason;
  final DailyRewardClaim? claim;

  const DailyRewardStatus({
    required this.eligible,
    required this.programEnabled,
    required this.available,
    required this.alreadyPlayed,
    required this.reason,
    this.claim,
  });

  factory DailyRewardStatus.fromJson(Map<String, dynamic> json) {
    final raw = json['claim'];
    return DailyRewardStatus(
      eligible: json['eligible'] != false,
      programEnabled: json['program_enabled'] != false,
      available: json['available'] == true,
      alreadyPlayed: json['already_played'] == true,
      reason: (json['reason'] ?? '').toString(),
      claim: raw is Map
          ? DailyRewardClaim.fromJson(Map<String, dynamic>.from(raw))
          : null,
    );
  }
}
