import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/utils/admin_utils.dart';

enum AdminOperationsHealth { loading, synced, partial, stale, unavailable }

enum AdminOperationsFilter { all, urgent, followUp, stable }

enum AdminOperationSeverity { urgent, followUp, stable }

class AdminOperationItem {
  final AdminDestinationId destination;
  final int count;
  final int secondaryCount;
  final AdminOperationSeverity severity;
  final int sortOrder;

  const AdminOperationItem({
    required this.destination,
    required this.count,
    required this.secondaryCount,
    required this.severity,
    required this.sortOrder,
  });
}

/// Typed presentation contract for Operations V2.
///
/// It only consumes aggregate fields already returned by the existing
/// `admin-console?section=overview` contract. Counts are not added together
/// because the endpoint does not guarantee that they are unique entities.
class AdminOperationsV2Model {
  final AdminOperationsHealth health;
  final DateTime? generatedAt;
  final List<AdminOperationItem> items;

  const AdminOperationsV2Model({
    required this.health,
    required this.generatedAt,
    required this.items,
  });

  factory AdminOperationsV2Model.fromOverview({
    required Map<String, dynamic> snapshot,
    required AdminCapabilities capabilities,
    required bool refreshing,
    required String error,
    DateTime? updatedAt,
  }) {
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
      (true, _, true, _) => AdminOperationsHealth.unavailable,
      (true, _, false, _) => AdminOperationsHealth.loading,
      (false, true, _, _) => AdminOperationsHealth.loading,
      (false, false, true, _) => AdminOperationsHealth.stale,
      (false, false, false, true) => AdminOperationsHealth.partial,
      _ => AdminOperationsHealth.synced,
    };

    final storeOpen = i(counts['store_open']);
    final groceryOpen = i(counts['grocery_open']);
    final supportPending = i(counts['support_pending']);
    final items = <AdminOperationItem>[
      if (capabilities.allows(AdminCapability.supportOperations))
        AdminOperationItem(
          destination: AdminDestinationId.supportWaiting,
          count: supportPending,
          secondaryCount: 0,
          severity: supportPending > 0
              ? AdminOperationSeverity.followUp
              : AdminOperationSeverity.stable,
          sortOrder: 1,
        ),
      if (capabilities.allows(AdminCapability.storeOperations))
        AdminOperationItem(
          destination: AdminDestinationId.storeOrders,
          count: storeOpen,
          secondaryCount: 0,
          severity: storeOpen > 0
              ? AdminOperationSeverity.followUp
              : AdminOperationSeverity.stable,
          sortOrder: 2,
        ),
      if (capabilities.allows(AdminCapability.groceryOperations))
        AdminOperationItem(
          destination: AdminDestinationId.groceryToday,
          count: groceryOpen,
          secondaryCount: 0,
          severity: groceryOpen > 0
              ? AdminOperationSeverity.followUp
              : AdminOperationSeverity.stable,
          sortOrder: 3,
        ),
    ]
      ..sort((left, right) {
        final severity = left.severity.index.compareTo(right.severity.index);
        if (severity != 0) return severity;
        final count = right.count.compareTo(left.count);
        if (count != 0) return count;
        return left.sortOrder.compareTo(right.sortOrder);
      });

    return AdminOperationsV2Model(
      health: health,
      generatedAt: generatedAt,
      items: List<AdminOperationItem>.unmodifiable(items),
    );
  }

  int get urgentLaneCount =>
      items.where((item) => item.severity == AdminOperationSeverity.urgent).length;

  int get followUpLaneCount => items
      .where((item) => item.severity == AdminOperationSeverity.followUp)
      .length;

  int get stableLaneCount =>
      items.where((item) => item.severity == AdminOperationSeverity.stable).length;

  int get pendingLaneCount => urgentLaneCount + followUpLaneCount;

  AdminOperationItem? get primaryItem =>
      pendingLaneCount == 0 ? null : items.first;

  List<AdminOperationItem> filtered(AdminOperationsFilter filter) {
    final severity = switch (filter) {
      AdminOperationsFilter.all => null,
      AdminOperationsFilter.urgent => AdminOperationSeverity.urgent,
      AdminOperationsFilter.followUp => AdminOperationSeverity.followUp,
      AdminOperationsFilter.stable => AdminOperationSeverity.stable,
    };
    if (severity == null) return items;
    return items.where((item) => item.severity == severity).toList(growable: false);
  }

  int filterCount(AdminOperationsFilter filter) => switch (filter) {
        AdminOperationsFilter.all => items.length,
        AdminOperationsFilter.urgent => urgentLaneCount,
        AdminOperationsFilter.followUp => followUpLaneCount,
        AdminOperationsFilter.stable => stableLaneCount,
      };
}
