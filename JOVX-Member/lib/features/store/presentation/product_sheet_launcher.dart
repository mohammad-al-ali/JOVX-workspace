import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../home/domain/home_offer.dart';
import '../../home/presentation/home_offer_sheet.dart';
import '../../partners/data/partner_directory_repository.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/presentation/open_partner_store.dart';
import '../../partners/presentation/partner_details_screen.dart'
    show PartnerPageTab;
import '../domain/product_place_repository.dart';
import 'product_navigation.dart';

/// The sheet of a product opened from a list (Home, the discounts, the Store):
/// «احصل عليه» opens the product's page and «عرض المتجر» the partner's page on
/// its store tab. A product that names no store has no «عرض المتجر».
///
/// For the partner's own «المتجر» tab use [showProductSheetInStore].
Future<void> showProductSheet(
  BuildContext context,
  HomeOffer offer, {
  required JovxController controller,
  PartnerDirectoryRepository directory =
      const SpringPartnerDirectoryRepository(),
  ProductPlaceRepository? places,
}) {
  Future<bool> showStore(BuildContext from, {VoidCallback? beforeOpen}) =>
      openPartnerOfStore(
        from,
        controller,
        offer.storeId,
        initialTab: PartnerPageTab.store,
        directory: directory,
        beforeOpen: beforeOpen,
      );
  final hasStore = offer.storeId.isNotEmpty;
  return showHomeOfferSheet(
    context,
    offer,
    onGetIt: (sheet) => openProductPage(
      sheet,
      offer,
      controller,
      places: places,
      onShowStore: hasStore ? (page) => showStore(page) : null,
    ),
    onShowStore: hasStore
        ? (sheet) => showStore(sheet, beforeOpen: () => Navigator.pop(sheet))
        : null,
  );
}
