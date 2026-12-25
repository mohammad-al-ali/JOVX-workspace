/// Whether each parked feature is shown in the app. The code of a feature
/// that is switched off stays, but no user can see or reach it.
///
/// `true` shows the feature, `false` hides it; nothing else has to change.
/// This only hides UI: the server still decides what each account may do.
abstract final class AdminFeatureVisibility {
  /// Grocery «دكان الحارة»: chip, home queue and tasks, records, destinations.
  static const bool grocery = false;

  /// Daily rewards «امسح واربح», with the delivery and prize receipt records.
  static const bool dailyRewards = false;

  /// Draws «السحوبات»: chip, home task, records.
  static const bool draws = false;

  /// Rewarded videos «شاهد واربح» and the whole legacy ads screen behind them.
  static const bool rewardedVideos = false;

  /// Monthly partner gifts «هدايا الشركاء».
  static const bool partnerGifts = false;

  /// General store «المتجر العام»: chip, home orders queue, shortcuts and order
  /// records. Its server part (products, stock, orders) is still on the old
  /// server, where nobody is signed in any more.
  static const bool generalStore = false;

  /// Points settings «النقاط» and the points records: still on the old server.
  static const bool pointsSettings = false;

  /// Records still read from the old server: direct purchases, partner
  /// activity, product decisions, a member's operations, administration
  /// activity and account deletion requests.
  static const bool legacyRecords = false;
}
