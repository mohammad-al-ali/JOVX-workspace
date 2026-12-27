import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../cart/data/api_cart_repository.dart';
import '../../home/domain/home_offer.dart';
import '../../home/presentation/home_offer_sheet.dart';
import '../data/directory_product_place_repository.dart';
import '../domain/product_place_repository.dart';
import 'product_details_screen.dart';

/// Closes the sheet [sheetContext] belongs to and opens the page «احصل عليه»
/// of [offer] in its place, so that back returns to the list the member was in.
///
/// The member's position is read now and only sent to the server. A null
/// [onShowStore] leaves «عرض المتجر» off the page.
void openProductPage(
  BuildContext sheetContext,
  HomeOffer offer,
  JovxController controller, {
  Future<bool> Function(BuildContext context)? onShowStore,
  ProductPlaceRepository? places,
}) {
  final navigator = Navigator.of(sheetContext);
  navigator.pop();
  navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => ProductDetailsScreen(
        offer: offer,
        userLatitude: controller.userLatitude,
        userLongitude: controller.userLongitude,
        onShowStore: onShowStore,
        places: places ?? const DirectoryProductPlaceRepository(),
        cart: controller.loggedIn ? const ApiCartRepository() : null,
      ),
    ),
  );
}

/// The sheet of a product opened inside its own store's page (the partner's
/// «المتجر» tab): only «احصل عليه», since the member is already in that store.
/// The page it opens has no «عرض المتجر» either.
Future<void> showProductSheetInStore(
  BuildContext context,
  HomeOffer offer, {
  required JovxController controller,
  ProductPlaceRepository? places,
}) => showHomeOfferSheet(
  context,
  offer,
  onGetIt: (sheet) => openProductPage(sheet, offer, controller, places: places),
);
