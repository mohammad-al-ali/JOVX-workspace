import 'jovx_l10n.dart';

/// The partner tiers: what a screen reader says, and the short names written on
/// the tab of a tier card.
abstract final class JovxPartnerTierStrings {
  static String get gold => jovxL10n.partnerTierGold;
  static String get silver => jovxL10n.partnerTierSilver;
  static String get bronze => jovxL10n.partnerTierBronze;

  static String get goldTab => jovxL10n.partnerTierGoldTab;
  static String get silverTab => jovxL10n.partnerTierSilverTab;
  static String get bronzeTab => jovxL10n.partnerTierBronzeTab;
}
