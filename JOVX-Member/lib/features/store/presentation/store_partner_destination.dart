import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../ads/presentation/sponsored_ad_destination.dart'
    show partnerForStore;
import '../../catalog/data/catalog_repository.dart';
import '../../partners/presentation/partner_details_screen.dart';
import '../domain/store_sections.dart';

/// The page of the partner behind a Store category section, built from what
/// the section says: its partner id, name, tier and stores (owner decision
/// 2026-12-15: «عرض الكل» opens the partner's own page).
///
/// The partner page is not given the stores' details: it looks them up itself
/// in the directory, as it does when an ad opens it, so only the ids are
/// needed. The old catalog's partner that owns one of the stores is used when
/// there is one (its picture and texts); otherwise the page gets a partner
/// named as the section names it, with the stores as its branches, which is
/// what the lookup matches the Spring stores by.
PartnerDetailsScreen storePartnerPage(
  JovxController controller,
  StoreSection section,
) {
  final legacy = controller.catalog?.partners ?? const <PartnerSummary>[];
  PartnerSummary? partner;
  for (final storeId in section.storeIds) {
    partner = partnerForStore(storeId, legacy);
    if (partner != null) break;
  }
  return PartnerDetailsScreen(
    controller: controller,
    partner: partner ?? _partnerOf(section),
    springPartnerId: section.partnerId,
    tier: section.tier,
    userLatitude: controller.userLatitude,
    userLongitude: controller.userLongitude,
  );
}

PartnerSummary _partnerOf(StoreSection section) => PartnerSummary(
  id: section.storeIds.isEmpty ? section.partnerId : section.storeIds.first,
  slug: '',
  name: section.partnerName,
  category: section.products.firstOrNull?.categoryName ?? '',
  discount: 0,
  imageUrl: '',
  description: '',
  location: '',
  featured: section.tier != null,
  branches: [
    for (final storeId in section.storeIds)
      PartnerBranch(
        id: storeId,
        name: section.partnerName,
        city: '',
        address: '',
        latitude: null,
        longitude: null,
      ),
  ],
);

/// Opens the partner's page from a section's «عرض الكل».
///
/// This is the one place the Store opens a partner: another change opens the
/// partner page directly on its «المتجر» tab, and only this call moves to it.
void openStorePartner(
  BuildContext context,
  JovxController controller,
  StoreSection section,
) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => storePartnerPage(controller, section)),
  );
}
