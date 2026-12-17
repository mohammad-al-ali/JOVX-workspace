import 'package:flutter/material.dart';

import '../../../core/widgets/jovx_snack.dart';
import 'partner_favourites_controller.dart';

/// Whether the signed-in account marked the partner as a favourite.
/// [springPartnerId] is the partner's id on the Spring API; a card that has
/// none shows no heart and never asks.
bool partnerIsFavorite(
  PartnerFavouritesController favourites,
  String springPartnerId,
) => favourites.isFavourite(springPartnerId);

/// The heart's action on a partner card. While signed out it is
/// [onSignedOutTap] (the visitor's gate sheet), or null so the heart shows but
/// cannot be pressed. A refusal from the server is shown; when the
/// server accepted, [onChanged] hears the heart's new state.
VoidCallback? partnerFavoriteAction(
  BuildContext context,
  PartnerFavouritesController favourites,
  String springPartnerId, {
  ValueChanged<bool>? onChanged,
  VoidCallback? onSignedOutTap,
}) {
  if (!favourites.signedIn) return onSignedOutTap;
  return () async {
    final outcome = await favourites.toggle(springPartnerId);
    final error = outcome.error;
    if (error != null && context.mounted) showJovxSnack(context, error);
    final favourite = outcome.favourite;
    if (favourite != null) onChanged?.call(favourite);
  };
}
