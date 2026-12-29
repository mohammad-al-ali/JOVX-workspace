import 'jovx_l10n.dart';

/// Words of Home's «امسح واربح» card (Arabic, RTL). The feature is an
/// announcement only for now.
abstract final class JovxDailyRewardStrings {
  static String get title => jovxL10n.dailyRewardTitle;
  static String get teaser => jovxL10n.dailyRewardTeaser;
  static String get action => jovxL10n.dailyRewardAction;

  /// What a tap says to a member while the feature is not released.
  static String get comingSoon => jovxL10n.dailyRewardComingSoon;
}
