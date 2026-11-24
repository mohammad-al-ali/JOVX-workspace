import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/utils/admin_utils.dart';

enum CommerceHubHealth { loading, synced, partial, stale, unavailable }

enum CommerceHubAction {
  partnerReview,
  partnersDirectory,
  storeReview,
  storeProducts,
  storeInventory,
  groceryProducts,
  groceryInventory,
  groceryManagement,
}

enum CommerceHubGroup { partners, store, grocery }

class CommerceHubItem {
  final CommerceHubAction action;
  final CommerceHubGroup group;
  final AdminDestinationId destination;
  final int? count;
  final bool attention;
  final int sortOrder;
  final Map<String, dynamic> payload;

  const CommerceHubItem({
    required this.action,
    required this.group,
    required this.destination,
    required this.count,
    required this.attention,
    required this.sortOrder,
    this.payload = const {},
  });
}

/// Read-only presentation contract for Partners & Commerce V2.
///
/// Every value comes from an existing Admin endpoint. The model does not infer
/// commercial totals, inventory risk, or partner readiness that the server did
/// not return.
class CommerceManagementV2Model {
  final CommerceHubHealth health;
  final DateTime? updatedAt;
  final int totalPartners;
  final int activePartners;
  final int pendingPartners;
  final int pendingProducts;
  final List<CommerceHubItem> items;

  const CommerceManagementV2Model({
    required this.health,
    required this.updatedAt,
    required this.totalPartners,
    required this.activePartners,
    required this.pendingPartners,
    required this.pendingProducts,
    required this.items,
  });

  factory CommerceManagementV2Model.fromResponses({
    required Map<String, dynamic> partners,
    required Map<String, dynamic> pendingPartnerResponse,
    required Map<String, dynamic> productReview,
    required AdminCapabilities capabilities,
    required bool loading,
    required bool hasLoaded,
    required int failedScopes,
    required int requestedScopes,
    DateTime? updatedAt,
  }) {
    final partnerRows = mapList(partners['rows']);
    final partnerSummary = mapOf(partners['summary']);
    final partnerMeta = mapOf(partners['meta']);
    final pendingRows = mapList(pendingPartnerResponse['rows']);
    final pendingSummary = mapOf(pendingPartnerResponse['summary']);
    final pendingMeta = mapOf(pendingPartnerResponse['meta']);

    final totalPartners = i(
      partnerSummary['total'],
      i(partnerMeta['total_count'], partnerRows.length),
    );
    final activePartners = i(
      partnerSummary['active'],
      partnerRows.where((row) => s(row['status']) == 'active').length,
    );
    final pendingPartners = i(
      pendingMeta['total_count'],
      i(pendingSummary['total'], pendingRows.length),
    );
    final pendingProducts = mapList(productReview['pending']).length;

    final health = switch ((hasLoaded, loading, failedScopes)) {
      (false, true, _) => CommerceHubHealth.loading,
      (false, false, _) => CommerceHubHealth.unavailable,
      (true, true, _) => CommerceHubHealth.loading,
      (true, false, 0) => CommerceHubHealth.synced,
      (true, false, _) when failedScopes >= requestedScopes =>
        CommerceHubHealth.stale,
      _ => CommerceHubHealth.partial,
    };

    final canPartners = capabilities.allows(AdminCapability.partners);
    final canCatalog = capabilities.allows(AdminCapability.storeCatalog);
    final canGrocery = capabilities.allows(AdminCapability.groceryManagement);
    final items = <CommerceHubItem>[
      if (canPartners && pendingPartners > 0)
        CommerceHubItem(
          action: CommerceHubAction.partnerReview,
          group: CommerceHubGroup.partners,
          destination: AdminDestinationId.partners,
          count: pendingPartners,
          attention: true,
          sortOrder: 0,
          payload: const {'initial_status': 'pending_approval'},
        ),
      if (canCatalog && pendingProducts > 0)
        CommerceHubItem(
          action: CommerceHubAction.storeReview,
          group: CommerceHubGroup.store,
          destination: AdminDestinationId.storeReview,
          count: pendingProducts,
          attention: true,
          sortOrder: 1,
        ),
      if (canPartners)
        CommerceHubItem(
          action: CommerceHubAction.partnersDirectory,
          group: CommerceHubGroup.partners,
          destination: AdminDestinationId.partners,
          count: totalPartners,
          attention: false,
          sortOrder: 10,
          payload: {
            if (partnerRows.isNotEmpty) 'initial_rows': partnerRows,
          },
        ),
      if (canCatalog)
        const CommerceHubItem(
          action: CommerceHubAction.storeProducts,
          group: CommerceHubGroup.store,
          destination: AdminDestinationId.storeProducts,
          count: null,
          attention: false,
          sortOrder: 20,
        ),
      if (canCatalog)
        const CommerceHubItem(
          action: CommerceHubAction.storeInventory,
          group: CommerceHubGroup.store,
          destination: AdminDestinationId.storeInventory,
          count: null,
          attention: false,
          sortOrder: 21,
        ),
      if (canGrocery)
        const CommerceHubItem(
          action: CommerceHubAction.groceryProducts,
          group: CommerceHubGroup.grocery,
          destination: AdminDestinationId.groceryProducts,
          count: null,
          attention: false,
          sortOrder: 30,
        ),
      if (canGrocery)
        const CommerceHubItem(
          action: CommerceHubAction.groceryInventory,
          group: CommerceHubGroup.grocery,
          destination: AdminDestinationId.groceryInventory,
          count: null,
          attention: false,
          sortOrder: 31,
        ),
      if (canGrocery)
        const CommerceHubItem(
          action: CommerceHubAction.groceryManagement,
          group: CommerceHubGroup.grocery,
          destination: AdminDestinationId.groceryManagement,
          count: null,
          attention: false,
          sortOrder: 32,
        ),
    ]..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));

    return CommerceManagementV2Model(
      health: health,
      updatedAt: updatedAt,
      totalPartners: canPartners ? totalPartners : 0,
      activePartners: canPartners ? activePartners : 0,
      pendingPartners: canPartners ? pendingPartners : 0,
      pendingProducts: canCatalog ? pendingProducts : 0,
      items: List.unmodifiable(items),
    );
  }

  List<CommerceHubItem> itemsFor(CommerceHubGroup group) =>
      List.unmodifiable(items.where((item) => item.group == group));

  CommerceHubItem? get primaryItem {
    for (final item in items) {
      if (item.attention) return item;
    }
    return null;
  }

  int get pendingDecisionCount => pendingPartners + pendingProducts;
}
