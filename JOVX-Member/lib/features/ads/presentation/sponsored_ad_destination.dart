import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../catalog/data/catalog_repository.dart';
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

/// Opens what an ad points to and says whether a page was opened (a click is
/// counted only then, or for an ad without a destination).
///
/// The partner page still comes from the legacy catalog, so a partner ad opens
/// only when its Spring store matches a legacy partner or branch. A product
/// ad opens nothing until the store is on Spring (owner decision 2026-12-04):
/// the legacy store does not know Spring product ids and would show "not
/// found".
bool openSponsoredAd(
  BuildContext context,
  JovxController controller,
  SponsoredAd ad,
) {
  switch (ad.destination) {
    case AdDestination.partner:
      final partner = partnerForStore(
        ad.storeId.isNotEmpty ? ad.storeId : ad.destinationId,
        controller.catalog?.partners ?? const [],
      );
      if (partner == null) return false;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PartnerDetailsScreen(
            controller: controller,
            partner: partner,
            userLatitude: controller.userLatitude,
            userLongitude: controller.userLongitude,
          ),
        ),
      );
      return true;
    case AdDestination.product:
    case AdDestination.none:
      return false;
  }
}
