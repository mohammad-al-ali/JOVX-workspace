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
/// yet, is read from the public directory and opened like the partners list
/// does. When it is not found, or the network fails, nothing opens (the
/// caller says so). Nothing opens either when [context] is gone by the time
/// the directory answers (the member left the screen that asked).
///
/// The page gets the member's position and, from the directory, the Spring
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

  final legacy = controller.catalog?.partners ?? const <PartnerSummary>[];
  final partner = partnerForStore(storeId, legacy);
  if (partner != null) {
    open(partner, null, null);
    return true;
  }
  final store = await findDirectoryStore(storeId, directory);
  if (store == null || !context.mounted) return false;
  final entries = directoryEntries([store], legacy);
  if (entries.isEmpty) return false;
  final entry = entries.first;
  open(entry.partner, entry.partnerId, entry.tier);
  return true;
}
