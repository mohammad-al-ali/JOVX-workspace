import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_component_metrics.dart';
import '../../../core/localization/jovx_product_strings.dart';
import '../../partners/presentation/widgets/show_store_button.dart';
import '../../store/presentation/product_badge.dart';
import '../../store/presentation/product_benefit_line.dart';
import '../../store/presentation/store_widgets.dart' show storeMoney;
import '../domain/home_offer.dart';
import 'home_discount_card.dart';
import 'home_redesign_widgets.dart';

/// What a button of the sheet does. It gets the sheet's own context, which is
/// the one to close the sheet and open the next page from.
typedef OfferSheetAction = void Function(BuildContext sheetContext);

/// Like [OfferSheetAction], for opening that takes a wait and may open
/// nothing: says whether a page opened.
typedef OfferSheetOpen = Future<bool> Function(BuildContext sheetContext);

/// The offer's details over the current page. The sheet closes by a drag, the
/// back button or a tap outside; it has no button for that.
///
/// [onGetIt] is «احصل عليه» and [onShowStore] is «عرض المتجر»; a button whose
/// action is null is not shown.
Future<void> showHomeOfferSheet(
  BuildContext context,
  HomeOffer offer, {
  OfferSheetAction? onGetIt,
  OfferSheetOpen? onShowStore,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: homeCardCream,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
  ),
  builder: (_) => Directionality(
    textDirection: TextDirection.rtl,
    child: HomeOfferSheet(
      offer: offer,
      onGetIt: onGetIt,
      onShowStore: onShowStore,
    ),
  ),
);

class HomeOfferSheet extends StatelessWidget {
  static const getItKey = Key('offer-sheet-get-it');

  /// Side by side only up to this text scale; larger text stacks them.
  static const _sideBySideMaxScale = 1.3;

  final HomeOffer offer;
  final OfferSheetAction? onGetIt;
  final OfferSheetOpen? onShowStore;
  const HomeOfferSheet({
    super.key,
    required this.offer,
    this.onGetIt,
    this.onShowStore,
  });

  @override
  Widget build(BuildContext context) {
    final from = [
      offer.storeName,
      offer.categoryName,
    ].where((part) => part.isNotEmpty).join(' · ');
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD9CFB6),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  HomeOfferImage(url: offer.imageUrl),
                  if (offer.discountPercent > 0 || offer.outOfStock)
                    PositionedDirectional(
                      top: 10,
                      start: 10,
                      end: 10,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (offer.discountPercent > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: homeCardGold,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${offer.discountPercent}%',
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: homeCardForest,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                          if (offer.outOfStock)
                            const ProductBadge.outOfStock(
                              key: Key('offer-sheet-out-of-stock'),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (from.isNotEmpty)
            Text(
              from,
              style: const TextStyle(color: JovxColors.gray, fontSize: 13),
            ),
          const SizedBox(height: 2),
          Text(
            offer.name,
            style: const TextStyle(
              color: homeCardForest,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
          if (offer.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(offer.description, style: const TextStyle(height: 1.5)),
          ],
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            children: [
              Text(
                storeMoney(offer.memberPrice),
                style: const TextStyle(
                  color: homeCardForest,
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                ),
              ),
              if (offer.price > offer.memberPrice)
                Text(
                  storeMoney(offer.price),
                  style: const TextStyle(
                    color: JovxColors.gray,
                    decoration: TextDecoration.lineThrough,
                    fontSize: 14,
                  ),
                ),
            ],
          ),
          if (productBenefitLine(offer) case final benefit?) ...[
            const SizedBox(height: 6),
            Text(
              benefit,
              style: const TextStyle(color: homeCardForest, fontSize: 14),
            ),
          ],
          if (onGetIt != null || onShowStore != null) ...[
            const SizedBox(height: 16),
            _buttons(context),
          ],
        ],
      ),
    );
  }

  /// «احصل عليه» (filled) and «عرض المتجر» (outlined): side by side up to text
  /// scale [_sideBySideMaxScale], one above the other for larger text. A label
  /// that does not fit its half wraps inside its button.
  Widget _buttons(BuildContext context) {
    const shape = StadiumBorder();
    const height = JovxComponentMetrics.buttonHeight;
    final getIt = onGetIt == null
        ? null
        : FilledButton(
            key: getItKey,
            onPressed: () => onGetIt!(context),
            style: FilledButton.styleFrom(
              backgroundColor: homeCardForest,
              foregroundColor: homeCardCream,
              shape: shape,
              minimumSize: const Size(0, height),
            ),
            child: const Text(
              JovxProductStrings.getIt,
              textAlign: TextAlign.center,
            ),
          );
    final store = onShowStore == null
        ? null
        : ShowStoreButton(
            open: (_) => onShowStore!(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: homeCardForest,
              side: const BorderSide(color: homeCardForest),
              shape: shape,
              minimumSize: const Size(0, height),
            ),
          );
    final buttons = [?getIt, ?store];
    if (buttons.length == 1) return buttons.single;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    if (scale > _sideBySideMaxScale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [buttons.first, const SizedBox(height: 10), buttons.last],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: buttons.first),
        const SizedBox(width: 10),
        Expanded(child: buttons.last),
      ],
    );
  }
}
