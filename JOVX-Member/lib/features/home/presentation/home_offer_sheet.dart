import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_button_styles.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_product_strings.dart';
import '../../partners/presentation/widgets/show_store_button.dart';
import '../../store/presentation/product_badge.dart';
import '../../store/presentation/product_headline.dart';
import '../domain/home_offer.dart';
import 'home_discount_card.dart';
import 'home_redesign_widgets.dart';

/// What a button of the sheet does. It gets the sheet's own context, which is
/// the one to close the sheet and open the next page from.
typedef OfferSheetAction = void Function(BuildContext sheetContext);

/// Like [OfferSheetAction], for opening that takes a wait and may open
/// nothing: says whether a page opened.
typedef OfferSheetOpen = Future<bool> Function(BuildContext sheetContext);

/// The offer's details over the current page, in the order and the look of the
/// product's page: the picture, the product and its price, a few of its words,
/// the buttons. The sheet closes by a drag, the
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
    textDirection: jovxTextDirection,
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
            borderRadius: BorderRadius.circular(JovxRadii.lg),
            child: SizedBox(
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  HomeOfferImage(url: offer.imageUrl),
                  if (offer.discountPercent > 0 || offer.outOfStock)
                    PositionedDirectional(
                      top: JovxSpacing.xs,
                      start: JovxSpacing.xs,
                      end: JovxSpacing.xs,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (offer.discountPercent > 0)
                            ProductBadge(
                              label: '${offer.discountPercent}%',
                              background: JovxColors.brandGold,
                              foreground: JovxColors.onBrandGold,
                              ltr: true,
                            ),
                          if (offer.outOfStock)
                            ProductBadge.outOfStock(
                              key: Key('offer-sheet-out-of-stock'),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: JovxSpacing.md),
          ProductHeadline(offer: offer),
          if (offer.description.isNotEmpty) ...[
            const SizedBox(height: JovxSpacing.sm),
            // The page behind «احصل عليه» has all of it.
            Text(
              offer.description,
              maxLines: onGetIt == null ? null : 3,
              overflow: onGetIt == null ? null : TextOverflow.ellipsis,
              style: JovxTypography.body,
            ),
          ],
          if (onGetIt != null || onShowStore != null) ...[
            const SizedBox(height: JovxSpacing.md),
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
    final getIt = onGetIt == null
        ? null
        : FilledButton(
            key: getItKey,
            onPressed: () => onGetIt!(context),
            style: JovxButtonStyles.primary,
            child: Text(
              JovxProductStrings.getIt,
              textAlign: TextAlign.center,
            ),
          );
    final store = onShowStore == null
        ? null
        : ShowStoreButton(open: (_) => onShowStore!(context));
    final buttons = [?getIt, ?store];
    if (buttons.length == 1) return buttons.single;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    if (scale > _sideBySideMaxScale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          buttons.first,
          const SizedBox(height: JovxSpacing.xs),
          buttons.last,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: buttons.first),
          const SizedBox(width: JovxSpacing.xs),
          Expanded(child: buttons.last),
        ],
      ),
    );
  }
}
