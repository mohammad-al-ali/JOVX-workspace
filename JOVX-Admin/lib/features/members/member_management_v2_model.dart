import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/utils/admin_utils.dart';

enum MemberHubHealth { loading, synced, partial, stale, unavailable }

class MemberHubItem {
  final AdminDestinationId destination;
  final int? count;
  final bool attention;
  final int sortOrder;

  const MemberHubItem({
    required this.destination,
    required this.count,
    required this.attention,
    required this.sortOrder,
  });
}

/// Permission-aware presentation contract for Members V2.
///
/// It consumes only the existing overview snapshot and never estimates card,
/// family, or application details that are not part of that response.
class MemberManagementV2Model {
  final MemberHubHealth health;
  final DateTime? generatedAt;
  final int totalMembers;
  final int activeMembers;
  final int pendingApplications;
  final int? pendingRenewals;
  int get totalPendingRequests => pendingApplications + (pendingRenewals ?? 0);
  final int activeActivationCodes;
  final List<MemberHubItem> items;

  const MemberManagementV2Model({
    required this.health,
    required this.generatedAt,
    required this.totalMembers,
    required this.activeMembers,
    required this.pendingApplications,
    this.pendingRenewals,
    required this.activeActivationCodes,
    required this.items,
  });

  factory MemberManagementV2Model.fromOverview({
    required Map<String, dynamic> snapshot,
    required AdminCapabilities capabilities,
    required bool refreshing,
    required String error,
    DateTime? updatedAt,
  }) {
    final stats = mapOf(snapshot['stats']);
    final counts = mapOf(snapshot['operation_counts']);
    final meta = mapOf(snapshot['meta']);
    final partial = b(meta['operation_counts_partial']);
    final generatedAt = DateTime.tryParse(s(meta['generated_at'])) ?? updatedAt;
    final health = switch ((
      snapshot.isEmpty,
      refreshing,
      error.isNotEmpty,
      partial,
    )) {
      (true, _, true, _) => MemberHubHealth.unavailable,
      (true, _, false, _) => MemberHubHealth.loading,
      (false, true, _, _) => MemberHubHealth.loading,
      (false, false, true, _) => MemberHubHealth.stale,
      (false, false, false, true) => MemberHubHealth.partial,
      _ => MemberHubHealth.synced,
    };

    final canMembers = capabilities.allows(AdminCapability.membersRead);
    final canCards = capabilities.allows(AdminCapability.cardsRead);
    final canReview = capabilities.allows(AdminCapability.membershipReview);
    final canCodes = capabilities.allows(AdminCapability.activationCodes);
    final totalMembers = canMembers ? i(stats['members']) : 0;
    final activeMembers = canMembers ? i(stats['active_members']) : 0;
    final pendingApplications =
        canReview ? i(counts['membership_pending']) : 0;
    final pendingRenewals = canReview && counts['membership_renewal_pending'] != null
        ? i(counts['membership_renewal_pending']) : null;
    final activeActivationCodes =
        canCodes ? i(stats['active_activation_codes']) : 0;

    final items = <MemberHubItem>[
      if (canReview)
        MemberHubItem(
          destination: AdminDestinationId.membershipReview,
          count: pendingApplications,
          attention: pendingApplications > 0,
          sortOrder: 0,
        ),
      if (canReview)
        MemberHubItem(
          destination: AdminDestinationId.membershipRenewals,
          count: pendingRenewals,
          attention: (pendingRenewals ?? 0) > 0,
          sortOrder: 1,
        ),
      if (canMembers)
        MemberHubItem(
          destination: AdminDestinationId.members,
          count: totalMembers,
          attention: false,
          sortOrder: 2,
        ),
      if (canCards)
        const MemberHubItem(
          destination: AdminDestinationId.cards,
          count: null,
          attention: false,
          sortOrder: 3,
        ),
      if (canCodes)
        MemberHubItem(
          destination: AdminDestinationId.activationCodes,
          count: activeActivationCodes,
          attention: false,
          sortOrder: 4,
        ),
    ]
      ..sort((left, right) {
        if (left.attention != right.attention) return left.attention ? -1 : 1;
        return left.sortOrder.compareTo(right.sortOrder);
      });

    return MemberManagementV2Model(
      health: health,
      generatedAt: generatedAt,
      totalMembers: totalMembers,
      activeMembers: activeMembers,
      pendingApplications: pendingApplications,
      pendingRenewals: pendingRenewals,
      activeActivationCodes: activeActivationCodes,
      items: List<MemberHubItem>.unmodifiable(items),
    );
  }

  MemberHubItem? get primaryItem {
    if (totalPendingRequests <= 0) return null;
    for (final item in items) {
      if (item.attention) return item;
    }
    return null;
  }
}

enum MemberListFilter { all, active, suspended, expired, other }

List<Map<String, dynamic>> filterMemberRows(
  Iterable<Map<String, dynamic>> rows,
  MemberListFilter filter,
) {
  if (filter == MemberListFilter.all) return List.unmodifiable(rows);
  const known = {'active', 'suspended', 'expired'};
  return List<Map<String, dynamic>>.unmodifiable(
    rows.where((row) {
      final status = effectiveMemberStatus(row);
      return switch (filter) {
        MemberListFilter.all => true,
        MemberListFilter.active => status == 'active',
        MemberListFilter.suspended => status == 'suspended',
        MemberListFilter.expired => status == 'expired',
        MemberListFilter.other => !known.contains(status),
      };
    }),
  );
}

String memberIntegrityKey(Map<String, dynamic> row) {
  final memberNumber = s(row['member_number']).trim().toUpperCase();
  if (memberNumber.isNotEmpty) return 'member:$memberNumber';

  final id = s(row['id']).trim();
  if (id.isNotEmpty) return 'id:$id';

  final profile = mapOf(row['profile']);
  final phone = s(profile['phone']).replaceAll(RegExp(r'[^0-9+]'), '');
  if (phone.isNotEmpty) return 'phone:$phone';

  return '';
}

Map<String, int> memberDuplicateCounts(Iterable<Map<String, dynamic>> rows) {
  final counts = <String, int>{};
  for (final row in rows) {
    final key = memberIntegrityKey(row);
    if (key.isEmpty) continue;
    counts[key] = (counts[key] ?? 0) + 1;
  }
  counts.removeWhere((_, count) => count < 2);
  return Map<String, int>.unmodifiable(counts);
}


String effectiveMemberStatus(Map<String, dynamic> row, {DateTime? now}) {
  final status = s(row['status']).toLowerCase();
  if (status != 'active') return status;
  final expiry = DateTime.tryParse(s(row['expires_at']));
  final start = DateTime.tryParse(s(row['starts_at']));
  final current = now ?? DateTime.now();
  if (expiry != null && !expiry.isAfter(current)) return 'expired';
  if (start != null && start.isAfter(current)) return 'pending';
  return status;
}
