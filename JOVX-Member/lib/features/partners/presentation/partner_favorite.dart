import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/widgets/jovx_snack.dart';

/// Whether the member has the partner among the favourites.
bool partnerIsFavorite(JovxController app, String partnerId) =>
    app.experience?.favorites.contains(partnerId) == true;

/// The heart's action on a partner card: null while signed out, so the heart
/// shows but cannot be pressed. A refusal from the server is shown.
VoidCallback? partnerFavoriteAction(
  BuildContext context,
  JovxController app,
  String partnerId,
) {
  if (!app.loggedIn) return null;
  return () async {
    final ok = await app.toggleFavorite(partnerId);
    if (!ok && context.mounted && app.experienceError.isNotEmpty) {
      showJovxSnack(context, app.experienceError);
    }
  };
}
