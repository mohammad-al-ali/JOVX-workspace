import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../partners/data/partner_directory_repository.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/presentation/partner_details_screen.dart';
import '../domain/sponsored_ads.dart';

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

/// Most pages of the public directory read to find an ad's store.
const adStoreLookupMaxPages = 4;

/// Finds the Spring store [storeId] in the public directory. There is no
/// route for one store, so this pages through the list (50 per page, at most
/// [adStoreLookupMaxPages] pages). Null when it is not found or the network
/// fails.
Future<DirectoryStore?> findDirectoryStore(
  String storeId,
  PartnerDirectoryRepository directory,
) async {
  if (storeId.isEmpty) return null;
  try {
    var offset = 0;
    for (var page = 0; page < adStoreLookupMaxPages; page++) {
      final answer = await directory.stores(offset: offset);
      for (final store in answer.items) {
        if (store.id == storeId) return store;
      }
      offset += answer.items.length;
      if (answer.items.isEmpty || offset >= answer.total) break;
    }
  } catch (_) {
    return null;
  }
  return null;
}

/// Opens what an ad points to and says whether a page was opened (a click is
/// counted only then, or for an ad without a destination).
///
/// A partner ad opens the legacy catalog partner that owns its store (matched
/// at once, before any wait). A store with no legacy match, such as a real
/// Spring partner not imported yet, is read from the public directory and
/// opened like the partners list does. When it is not found, or the network
/// fails, nothing opens. A product ad opens nothing until the store is on
/// Spring (owner decision 2026-12-04): the legacy store does not know Spring
/// product ids and would show "not found".
Future<bool> openSponsoredAd(
  BuildContext context,
  JovxController controller,
  SponsoredAd ad, {
  PartnerDirectoryRepository directory =
      const SpringPartnerDirectoryRepository(),
}) async {
  switch (ad.destination) {
    case AdDestination.partner:
      final storeId = ad.storeId.isNotEmpty ? ad.storeId : ad.destinationId;
      final legacy = controller.catalog?.partners ?? const <PartnerSummary>[];
      final partner = partnerForStore(storeId, legacy);
      if (partner != null) {
        _openPartner(context, controller, partner, null, null);
        return true;
      }
      final store = await findDirectoryStore(storeId, directory);
      if (store == null || !context.mounted) return false;
      final entries = directoryEntries([store], legacy);
      if (entries.isEmpty) return false;
      final entry = entries.first;
      _openPartner(
        context,
        controller,
        entry.partner,
        entry.partnerId,
        entry.tier,
      );
      return true;
    case AdDestination.product:
    case AdDestination.none:
      return false;
  }
}

void _openPartner(
  BuildContext context,
  JovxController controller,
  PartnerSummary partner,
  String? springPartnerId,
  PartnerTier? tier,
) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => PartnerDetailsScreen(
        controller: controller,
        partner: partner,
        springPartnerId: springPartnerId,
        tier: tier,
        userLatitude: controller.userLatitude,
        userLongitude: controller.userLongitude,
      ),
    ),
  );
}
