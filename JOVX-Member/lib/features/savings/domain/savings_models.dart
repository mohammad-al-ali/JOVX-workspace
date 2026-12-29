import '../../../core/localization/jovx_l10n.dart';

class SavingsSummary {
  final int confirmedCount;
  final int reversedCount;
  final int partnerConfirmedCount;
  final int storeCompletedCount;
  final int grossTotalSyp;
  final int netTotalSyp;
  final int partnerSavingsSyp;
  final int storeSavingsSyp;
  final int monthSavingsSyp;
  final int monthTransactions;

  const SavingsSummary({
    required this.confirmedCount,
    required this.reversedCount,
    required this.partnerConfirmedCount,
    required this.storeCompletedCount,
    required this.grossTotalSyp,
    required this.netTotalSyp,
    required this.partnerSavingsSyp,
    required this.storeSavingsSyp,
    required this.monthSavingsSyp,
    required this.monthTransactions,
  });

  factory SavingsSummary.fromJson(Map<String, dynamic> json) {
    return SavingsSummary(
      confirmedCount: (json['confirmed_count'] as num?)?.toInt() ?? 0,
      reversedCount: (json['reversed_count'] as num?)?.toInt() ?? 0,
      partnerConfirmedCount:
          (json['partner_confirmed_count'] as num?)?.toInt() ??
              (json['confirmed_count'] as num?)?.toInt() ??
              0,
      storeCompletedCount:
          (json['store_completed_count'] as num?)?.toInt() ?? 0,
      grossTotalSyp: (json['gross_total_syp'] as num?)?.toInt() ?? 0,
      netTotalSyp: (json['net_total_syp'] as num?)?.toInt() ?? 0,
      partnerSavingsSyp:
          (json['partner_savings_syp'] as num?)?.toInt() ?? 0,
      storeSavingsSyp:
          (json['store_savings_syp'] as num?)?.toInt() ?? 0,
      monthSavingsSyp:
          (json['month_savings_syp'] as num?)?.toInt() ?? 0,
      monthTransactions:
          (json['month_transactions'] as num?)?.toInt() ?? 0,
    );
  }
}

class SavingsTransaction {
  final String id;
  final String source;
  final String partnerId;
  final String partnerName;
  final String branchName;
  final String category;
  final String reference;
  final int grossSyp;
  final int discountSyp;
  final int netSyp;
  final int deliverySyp;
  final int paidTotalSyp;
  final String status;
  final DateTime? confirmedAt;
  final DateTime? reversedAt;

  const SavingsTransaction({
    required this.id,
    required this.source,
    required this.partnerId,
    required this.partnerName,
    required this.branchName,
    this.category = '',
    required this.reference,
    required this.grossSyp,
    required this.discountSyp,
    required this.netSyp,
    required this.deliverySyp,
    required this.paidTotalSyp,
    required this.status,
    required this.confirmedAt,
    required this.reversedAt,
  });

  bool get isReversed => status == 'reversed';
  bool get isStore => source == 'store';
  bool get isPartner => !isStore;

  factory SavingsTransaction.fromJson(Map<String, dynamic> json) {
    return SavingsTransaction(
      id: (json['id'] ?? '').toString(),
      source: (json['source'] ?? 'partner').toString(),
      partnerId: (json['partner_id'] ?? '').toString(),
      partnerName: (json['merchant_name'] ??
              json['partner_name'] ??
              jovxL10n.commonPartnerFallback)
          .toString(),
      branchName: (json['branch_name'] ?? '').toString(),
      category: (json['category'] ?? json['partner_category'] ?? '').toString(),
      reference:
          (json['reference'] ?? json['order_number'] ?? '').toString(),
      grossSyp: (json['gross_syp'] as num?)?.toInt() ?? 0,
      discountSyp: (json['discount_syp'] as num?)?.toInt() ?? 0,
      netSyp: (json['net_syp'] as num?)?.toInt() ?? 0,
      deliverySyp: (json['delivery_syp'] as num?)?.toInt() ?? 0,
      paidTotalSyp: (json['paid_total_syp'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? '').toString(),
      confirmedAt: _date(json['occurred_at'] ?? json['confirmed_at']),
      reversedAt: _date(json['reversed_at']),
    );
  }
}

class SavingsPartnerRank {
  final String partnerId;
  final String partnerName;
  final int transactions;
  final int savingsSyp;

  const SavingsPartnerRank({
    required this.partnerId,
    required this.partnerName,
    required this.transactions,
    required this.savingsSyp,
  });

  factory SavingsPartnerRank.fromJson(Map<String, dynamic> json) {
    return SavingsPartnerRank(
      partnerId: (json['partner_id'] ?? '').toString(),
      partnerName:
          (json['merchant_name'] ?? json['partner_name'] ?? jovxL10n.commonPartnerFallback)
              .toString(),
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      savingsSyp: (json['savings_syp'] as num?)?.toInt() ?? 0,
    );
  }
}

class SavingsSnapshot {
  final String memberNumber;
  final String membershipStatus;
  final int daysRemaining;
  final int totalSavings;
  final int familyTotalSavings;
  final int personalSavings;
  final bool isFamily;
  final bool walletShared;
  final int householdSize;
  final SavingsSummary summary;
  final List<SavingsTransaction> rows;
  final List<SavingsPartnerRank> ranking;

  const SavingsSnapshot({
    required this.memberNumber,
    required this.membershipStatus,
    required this.daysRemaining,
    required this.totalSavings,
    required this.familyTotalSavings,
    required this.personalSavings,
    required this.isFamily,
    required this.walletShared,
    required this.householdSize,
    required this.summary,
    required this.rows,
    required this.ranking,
  });

  factory SavingsSnapshot.fromJson(Map<String, dynamic> json) {
    final rows = (json['rows'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => SavingsTransaction.fromJson(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList();
    final serverRanking = (json['ranking'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => SavingsPartnerRank.fromJson(
            Map<String, dynamic>.from(row),
          ),
        )
        .where((row) => row.savingsSyp > 0)
        .toList();

    return SavingsSnapshot(
      memberNumber: (json['member_number'] ?? '').toString(),
      membershipStatus: (json['membership_status'] ?? '').toString(),
      daysRemaining: (json['days_remaining'] as num?)?.toInt() ?? 0,
      totalSavings: (json['total_savings'] as num?)?.toInt() ?? 0,
      familyTotalSavings: (json['family_total_savings'] as num?)?.toInt() ?? (json['total_savings'] as num?)?.toInt() ?? 0,
      personalSavings: (json['personal_savings'] as num?)?.toInt() ?? (json['total_savings'] as num?)?.toInt() ?? 0,
      isFamily: json['is_family'] == true,
      walletShared: json['wallet_shared'] == true,
      householdSize: (json['household_size'] as num?)?.toInt() ?? 1,
      summary: SavingsSummary.fromJson(
        Map<String, dynamic>.from(json['summary'] as Map? ?? const {}),
      ),
      rows: rows,
      ranking: serverRanking.isNotEmpty
          ? serverRanking
          : _rankingFromTransactions(rows),
    );
  }
}

List<SavingsPartnerRank> _rankingFromTransactions(
  List<SavingsTransaction> transactions,
) {
  final grouped = <String, SavingsPartnerRank>{};
  for (final row in transactions) {
    if (row.isReversed || row.discountSyp <= 0) continue;
    final normalizedName = row.partnerName.trim().toLowerCase();
    final key = row.partnerId.trim().isNotEmpty
        ? 'partner:${row.partnerId.trim()}'
        : 'merchant:$normalizedName';
    final current = grouped[key];
    grouped[key] = SavingsPartnerRank(
      partnerId: row.partnerId,
      partnerName: row.partnerName.trim().isEmpty ? jovxL10n.commonPartnerFallback : row.partnerName,
      transactions: (current?.transactions ?? 0) + 1,
      savingsSyp: (current?.savingsSyp ?? 0) + row.discountSyp,
    );
  }

  final ranking = grouped.values.toList()
    ..sort((a, b) {
      final bySavings = b.savingsSyp.compareTo(a.savingsSyp);
      if (bySavings != 0) return bySavings;
      return a.partnerName.compareTo(b.partnerName);
    });
  return ranking;
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
