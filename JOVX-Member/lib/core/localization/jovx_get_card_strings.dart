import 'jovx_l10n.dart';

/// Words of «احصل على البطاقة»: the sheet «امسح واربح» and the bar's «شاهد واربح»
/// open for a visitor and for a family member, and the ready message its button opens WhatsApp with
/// (Arabic, RTL; owner decisions 2026-12-19). The message can be edited before
/// it is sent.
abstract final class JovxGetCardStrings {
  /// The one button of the sheet.
  static String get button => jovxL10n.getCardButton;

  /// The sheet's sentence for a visitor, under «هذه الميزة للأعضاء». [feature]
  /// is the name of what he tapped («امسح واربح», «شاهد واربح»).
  static String visitorBody(String feature) =>
      jovxL10n.getCardVisitorBody(feature);

  /// The sheet's sentence for a family member, under «لصاحب البطاقة فقط».
  static String get familyBody =>
      jovxL10n.getCardFamilyBody;

  /// The message typed for a visitor.
  static String get visitorMessage => jovxL10n.getCardVisitorMessage;

  /// The message typed for a family member.
  static String get familyMessage =>
      jovxL10n.getCardFamilyMessage;

  /// WhatsApp did not open, or administration has set no number yet.
  static String get unavailable => jovxL10n.getCardUnavailable;
}
