import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../partners/data/directory_store_lookup.dart';
import '../../partners/data/partner_directory_repository.dart';
import '../../partners/domain/partner_directory.dart'
    show PartnerDirectoryRepository;
import '../../partners/presentation/open_partner_store.dart';
import '../domain/sponsored_ads.dart';

export '../../partners/presentation/open_partner_store.dart'
    show partnerForStore;

/// Most pages of the public directory read to find an ad's store.
const adStoreLookupMaxPages = storeLookupMaxPages;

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
}) {
  switch (ad.destination) {
    case AdDestination.partner:
      final storeId = ad.storeId.isNotEmpty ? ad.storeId : ad.destinationId;
      return openPartnerOfStore(
        context,
        controller,
        storeId,
        directory: directory,
      );
    case AdDestination.product:
    case AdDestination.none:
      return Future.value(false);
  }
}
