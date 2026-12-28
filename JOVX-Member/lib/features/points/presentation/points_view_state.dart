import '../domain/points_models.dart';
import '../../../core/localization/jovx_l10n.dart';

/// One interpretation of the live response for the hero and details.
class PointsViewState {
  final PointsSnapshot data;
  final bool fresh;

  const PointsViewState(this.data, {this.fresh = true});

  bool get known => fresh && data.economy.statusKnown;
  bool get storeEarning => known && data.economy.enabled && data.economy.storePurchaseEnabled;
  bool get partnerEarning => known && data.economy.enabled && data.economy.partnerPurchaseEnabled;

  String get earningLabel {
    if (!known) return jovxL10n.pointsEarningUnknown;
    if (storeEarning && partnerEarning) return jovxL10n.pointsEarningAll;
    if (storeEarning) return jovxL10n.pointsEarningStore;
    if (partnerEarning) return jovxL10n.pointsEarningPartners;
    return jovxL10n.pointsEarningPaused;
  }
}
