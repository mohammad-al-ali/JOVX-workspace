import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../catalog/data/catalog_repository.dart';
import '../data/directory_store_lookup.dart';
import '../data/partner_directory_repository.dart';
import '../domain/partner_directory.dart';
import 'partner_details_screen.dart';

/// The legacy catalog partner that owns [storeId] (the partner page still
/// comes from the legacy catalog), matched by branch id or partner id.
PartnerSummary? partnerForStore(String storeId, List<PartnerSummary> partners) {
  if (storeId.isEmpty) return null;
  for (final partner in partners) {
    if (partner.id == storeId) return partner;
    if (partner.branches.any((branch) => branch.id == storeId)) return partner;
  }
  return null;
}

/// Opens the page of the partner that owns the store [storeId] and says
/// whether a page was opened.
///
/// A store that matches the legacy catalog opens at once, before any wait. A
/// store with no legacy match, such as a real Spring partner not imported
/// yet, is read from the single-store route and opened like the partners list
/// does. When it is not found, or the network fails, nothing opens (the
/// caller says so). Nothing opens either when [context] is gone by the time
/// the server answers (the member left the screen that asked).
///
/// The page gets the member's position and, from the store, the Spring
/// partner id and tier. It is not given the stores: it looks up all of the
/// partner's stores itself. [initialTab] asks it to open on «المتجر».
/// [beforeOpen] runs right before the page is pushed (a sheet closing
/// itself); it does not run when nothing opens.
Future<bool> openPartnerOfStore(
  BuildContext context,
  JovxController controller,
  String storeId, {
  PartnerPageTab initialTab = PartnerPageTab.overview,
  PartnerDirectoryRepository directory =
      const SpringPartnerDirectoryRepository(),
  VoidCallback? beforeOpen,
}) async {
  final navigator = Navigator.of(context);
  void open(
    PartnerSummary partner,
    String? springPartnerId,
    PartnerTier? tier,
  ) {
    beforeOpen?.call();
    navigator.push(
      MaterialPageRoute(
        builder: (_) => PartnerDetailsScreen(
          controller: controller,
          partner: partner,
          springPartnerId: springPartnerId,
          tier: tier,
          userLatitude: controller.userLatitude,
          userLongitude: controller.userLongitude,
          initialTab: initialTab,
        ),
      ),
    );
  }

  // A store of the legacy catalog opens at once, before any wait.
  final legacy = partnerForStore(storeId, controller.catalog?.partners ?? const <PartnerSummary>[]);
  if (legacy != null) {
    open(legacy, null, null);
    return true;
  }
  final target = await resolvePartnerPage(controller, storeId, directory: directory);
  if (target == null || !context.mounted) return false;
  open(target.partner, target.springPartnerId, target.tier);
  return true;
}

/// The partner page's inputs for a store.
class PartnerPageTarget {
  const PartnerPageTarget(this.partner, this.springPartnerId, this.tier);

  final PartnerSummary partner;
  final String? springPartnerId;
  final PartnerTier? tier;
}

/// Finds the partner that owns [storeId]: in the legacy catalog at once, otherwise through the
/// single-store route. Null when the store is not found or the network fails.
Future<PartnerPageTarget?> resolvePartnerPage(
  JovxController controller,
  String storeId, {
  PartnerDirectoryRepository directory = const SpringPartnerDirectoryRepository(),
}) async {
  final legacy = controller.catalog?.partners ?? const <PartnerSummary>[];
  final partner = partnerForStore(storeId, legacy);
  if (partner != null) return PartnerPageTarget(partner, null, null);
  final store = await findDirectoryStore(storeId, directory);
  if (store == null) return null;
  final entries = directoryEntries([store], legacy);
  if (entries.isEmpty) return null;
  final entry = entries.first;
  return PartnerPageTarget(entry.partner, entry.partnerId, entry.tier);
}
