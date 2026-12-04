import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../partners/presentation/partner_details_screen.dart';
import '../../store/presentation/store_controller.dart';
import '../../store/presentation/store_member_gate.dart';
import '../../store/presentation/store_product_screen.dart';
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

/// Opens what an ad points to: the partner page or the store product.
void openSponsoredAd(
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
      if (partner == null) return;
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
    case AdDestination.product:
      if (ad.destinationId.isEmpty) return;
      final store = JovxStoreController.shared(app: controller);
      unawaited(store.initialize());
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StoreProductScreen(
            store: store,
            productCode: ad.destinationId,
            onRequireLogin: () => requireStoreMemberLogin(context, controller),
          ),
        ),
      );
    case AdDestination.none:
      return;
  }
}
