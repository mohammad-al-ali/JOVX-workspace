import '../../../core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/localization/jovx_l10n.dart';

int _asInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _asString(dynamic value, [String fallback = '']) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const <String, dynamic>{};
}

DateTime? _asDate(dynamic value) => DateTime.tryParse(value?.toString() ?? '');

String formatSyp(int value) => JovxCurrency.formatWithUnit(value);

class PartnerAssignment {
  final String staffId;
  final String role;
  final String partnerId;
  final String partnerName;
  final int defaultDiscountBps;
  final String branchId;
  final String branchName;

  const PartnerAssignment({
    required this.staffId,
    required this.role,
    required this.partnerId,
    required this.partnerName,
    required this.defaultDiscountBps,
    required this.branchId,
    required this.branchName,
  });

  factory PartnerAssignment.fromJson(Map<String, dynamic> json) {
    final partner = _asMap(json['partner']);
    final branch = _asMap(json['branch']);
    return PartnerAssignment(
      staffId: _asString(json['staff_id']),
      role: _asString(json['role'], 'staff'),
      partnerId: _asString(partner['id']),
      partnerName: _asString(partner['name'], jovxL10n.commonPartnerFallback),
      defaultDiscountBps: _asInt(partner['default_discount_bps']),
      branchId: _asString(branch['id']),
      branchName: _asString(branch['name'], jovxL10n.commonBranchFallback),
    );
  }
}

class PartnerTransaction {
  final String id;
  final String memberName;
  final String memberNumber;
  final String branchName;
  final String status;
  final int grossSyp;
  final int discountSyp;
  final int netSyp;
  final int discountBps;
  final DateTime? confirmedAt;

  const PartnerTransaction({
    required this.id,
    required this.memberName,
    required this.memberNumber,
    required this.branchName,
    required this.status,
    required this.grossSyp,
    required this.discountSyp,
    required this.netSyp,
    required this.discountBps,
    required this.confirmedAt,
  });

  bool get isReversed => status == 'reversed';

  factory PartnerTransaction.fromJson(Map<String, dynamic> json) {
    return PartnerTransaction(
      id: _asString(json['id']),
      memberName: _asString(json['member_name'], jovxL10n.commonMemberFallback),
      memberNumber: _asString(json['member_number']),
      branchName: _asString(json['branch_name']),
      status: _asString(json['status'], 'confirmed'),
      grossSyp: _asInt(json['gross_syp']),
      discountSyp: _asInt(json['discount_syp']),
      netSyp: _asInt(json['net_syp']),
      discountBps: _asInt(json['discount_bps']),
      confirmedAt: _asDate(json['confirmed_at']),
    );
  }
}

class PartnerMe {
  final PartnerAssignment assignment;
  final List<PartnerTransaction> recentTransactions;

  const PartnerMe({
    required this.assignment,
    required this.recentTransactions,
  });

  factory PartnerMe.fromJson(Map<String, dynamic> json) {
    final rawAssignment = _asMap(
      json['active_assignment'] ??
          ((json['assignments'] is List && (json['assignments'] as List).isNotEmpty)
              ? (json['assignments'] as List).first
              : null),
    );
    if (rawAssignment.isEmpty) {
      throw JovxApiException('PARTNER_ACCESS_NOT_ASSIGNED');
    }
    final rawTransactions = json['recent_transactions'] is List
        ? json['recent_transactions'] as List
        : const [];
    return PartnerMe(
      assignment: PartnerAssignment.fromJson(rawAssignment),
      recentTransactions: rawTransactions
          .whereType<Map>()
          .map((e) => PartnerTransaction.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
    );
  }
}

