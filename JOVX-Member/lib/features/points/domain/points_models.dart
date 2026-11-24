
class PointsEconomy {
  final bool enabled;
  final bool redemptionEnabled;
  final bool dailyLoginEnabled;
  final int dailyLoginPoints;
  final bool partnerPurchaseEnabled;
  final bool storePurchaseEnabled;
  final int dailyMemberPointsCap;
  final bool statusKnown;

  const PointsEconomy({
    required this.enabled,
    required this.redemptionEnabled,
    required this.dailyLoginEnabled,
    required this.dailyLoginPoints,
    required this.partnerPurchaseEnabled,
    required this.storePurchaseEnabled,
    required this.dailyMemberPointsCap,
    this.statusKnown = true,
  });

  factory PointsEconomy.fromJson(Map<String, dynamic> json) {
    return PointsEconomy(
      enabled: json['enabled'] == true,
      redemptionEnabled: json['redemption_enabled'] == true,
      dailyLoginEnabled: json['daily_login_enabled'] == true,
      dailyLoginPoints: (json['daily_login_points'] as num?)?.toInt() ?? 1,
      partnerPurchaseEnabled: json['partner_purchase_enabled'] == true,
      storePurchaseEnabled: json['store_purchase_enabled'] == true,
      dailyMemberPointsCap: (json['daily_member_points_cap'] as num?)?.toInt() ?? 0,
      statusKnown: ['enabled', 'store_purchase_enabled',
        'partner_purchase_enabled', 'redemption_enabled']
          .every((key) => json[key] is bool),
    );
  }
}

class PointsRule {
  final int sypPerPoint;
  final int redemptionSypPerPoint;

  const PointsRule({required this.sypPerPoint, required this.redemptionSypPerPoint});

  factory PointsRule.fromJson(Map<String, dynamic> json) {
    return PointsRule(
      sypPerPoint: (json['syp_per_point'] as num?)?.toInt() ?? 10000,
      redemptionSypPerPoint: (json['redemption_syp_per_point'] as num?)?.toInt() ?? 100,
    );
  }
}

class PointsSummary {
  final double earnedTotal;
  final double spentTotal;
  final int entries;

  const PointsSummary({
    required this.earnedTotal,
    required this.spentTotal,
    required this.entries,
  });

  factory PointsSummary.fromJson(Map<String, dynamic> json) {
    return PointsSummary(
      earnedTotal: (json['earned_total'] as num?)?.toDouble() ?? 0.0,
      spentTotal: (json['spent_total'] as num?)?.toDouble() ?? 0.0,
      entries: (json['entries'] as num?)?.toInt() ?? 0,
    );
  }
}

class PointsEntry {
  final String id;
  final String direction;
  final double points;
  final String sourceType;
  final String sourceRef;
  final DateTime? createdAt;
  final int grossSyp;
  final String partnerName;

  const PointsEntry({
    required this.id,
    required this.direction,
    required this.points,
    required this.sourceType,
    required this.sourceRef,
    required this.createdAt,
    required this.grossSyp,
    required this.partnerName,
  });

  bool get isCredit => direction == 'credit';

  factory PointsEntry.fromJson(Map<String, dynamic> json) {
    final metadata = json['metadata'] is Map ? json['metadata'] as Map : const {};
    String firstName(List<dynamic> values) => values
        .whereType<String>().map((value) => value.trim())
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    return PointsEntry(
      id: (json['id'] ?? '').toString(),
      direction: (json['direction'] ?? '').toString(),
      points: (json['points'] as num?)?.toDouble() ?? 0.0,
      sourceType: (json['source_type'] ?? '').toString(),
      sourceRef: (json['source_ref'] ?? '').toString(),
      createdAt: _date(json['created_at']),
      grossSyp: (json['gross_syp'] as num?)?.toInt() ?? 0,
      partnerName: firstName([json['partner_name'], json['seller_name'],
        metadata['seller'], metadata['seller_name'], metadata['partner_name']]),
    );
  }
}

class PointsReward {
  final String productCode;
  final String name;
  final String category;
  final int pointsPrice;
  final int stockQty;
  final String fulfillment;
  final String sellerName;
  final String imageUrl;

  const PointsReward({
    required this.productCode,
    required this.name,
    required this.category,
    required this.pointsPrice,
    required this.stockQty,
    required this.fulfillment,
    required this.sellerName,
    required this.imageUrl,
  });

  factory PointsReward.fromJson(Map<String, dynamic> json) {
    return PointsReward(
      productCode: (json['product_code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      pointsPrice: (json['points_price'] as num?)?.toInt() ?? 0,
      stockQty: (json['stock_qty'] as num?)?.toInt() ?? 0,
      fulfillment: (json['fulfillment'] ?? '').toString(),
      sellerName: (json['seller_name'] ?? '').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
    );
  }
}

class PointsMission {
  final String id;
  final String title;
  final String description;
  final String metric;
  final int targetValue;
  final int rewardPoints;
  final int progressValue;
  final bool completed;
  final DateTime? endsAt;

  const PointsMission({
    required this.id,
    required this.title,
    required this.description,
    required this.metric,
    required this.targetValue,
    required this.rewardPoints,
    required this.progressValue,
    required this.completed,
    required this.endsAt,
  });

  double get progress => targetValue <= 0 ? 0 : (progressValue / targetValue).clamp(0, 1).toDouble();

  factory PointsMission.fromJson(Map<String, dynamic> json) {
    return PointsMission(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      metric: (json['metric'] ?? '').toString(),
      targetValue: (json['target_value'] as num?)?.toInt() ?? 1,
      rewardPoints: (json['reward_points'] as num?)?.toInt() ?? 0,
      progressValue: (json['progress_value'] as num?)?.toInt() ?? 0,
      completed: json['completed'] == true,
      endsAt: _date(json['ends_at']),
    );
  }
}

class PointsSnapshot {
  final int balance;
  final String memberNumber;
  final PointsRule rule;
  final PointsSummary summary;
  final List<PointsEntry> rows;
  final List<PointsReward> rewards;
  final bool redemptionEnabled;
  final bool membershipActive;
  final String walletStatus;
  final int balanceValueSyp;
  final int availableBalance;
  final int frozenBalance;
  final DateTime? membershipExpiresAt;
  final PointsEconomy economy;
  final bool isFamilyWallet;
  final String membershipKind;
  final bool hasMore;
  final Map<String, dynamic>? nextCursor;

  const PointsSnapshot({
    required this.balance,
    required this.memberNumber,
    required this.rule,
    required this.summary,
    required this.rows,
    required this.rewards,
    required this.redemptionEnabled,
    required this.membershipActive,
    required this.walletStatus,
    required this.balanceValueSyp,
    required this.availableBalance,
    required this.frozenBalance,
    required this.membershipExpiresAt,
    required this.economy,
    required this.isFamilyWallet,
    required this.membershipKind,
    this.hasMore = false,
    this.nextCursor,
  });

  factory PointsSnapshot.fromJson(Map<String, dynamic> json) {
    return PointsSnapshot(
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      memberNumber: (json['member_number'] ?? '').toString(),
      rule: PointsRule.fromJson(
        Map<String, dynamic>.from(json['rule'] as Map? ?? const {}),
      ),
      summary: PointsSummary.fromJson(
        Map<String, dynamic>.from(json['summary'] as Map? ?? const {}),
      ),
      rows: (json['rows'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => PointsEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      rewards: (json['rewards'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => PointsReward.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      redemptionEnabled: json['redemption_enabled'] == true,
      membershipActive: json['membership_active'] != false,
      walletStatus: (json['wallet_status'] ?? 'active').toString(),
      balanceValueSyp: (json['balance_value_syp'] as num?)?.toInt() ?? 0,
      availableBalance: (json['available_balance'] as num?)?.toInt() ?? ((json['balance'] as num?)?.toInt() ?? 0),
      frozenBalance: (json['frozen_balance'] as num?)?.toInt() ?? 0,
      membershipExpiresAt: _date(json['membership_expires_at']),
      economy: PointsEconomy.fromJson(
        Map<String, dynamic>.from(json['economy'] as Map? ?? const {}),
      ),
      isFamilyWallet: json['wallet_shared'] == true || json['membership_kind'] == 'family',
      membershipKind: (json['membership_kind'] ?? 'primary').toString(),
      hasMore: json['has_more'] == true,
      nextCursor: json['next_cursor'] is Map
          ? Map<String, dynamic>.from(json['next_cursor'] as Map) : null,
    );
  }
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
