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
}
