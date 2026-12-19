/// Words of «احصل على البطاقة»: the sheet «امسح واربح» and the bar's «شاهد واربح»
/// open for a visitor and for a family member, and the ready message its button opens WhatsApp with
/// (Arabic, RTL; owner decisions 2026-12-19). The message can be edited before
/// it is sent.
abstract final class JovxGetCardStrings {
  /// The one button of the sheet.
  static const button = 'احصل على البطاقة';

  /// The sheet's sentence for a visitor, under «هذه الميزة للأعضاء». [feature]
  /// is the name of what he tapped («امسح واربح», «شاهد واربح»).
  static String visitorBody(String feature) =>
      '«$feature» لأصحاب بطاقة JOVX. تواصل معنا على واتساب لتعرف كيف تحصل على بطاقتك.';

  /// The sheet's sentence for a family member, under «لصاحب البطاقة فقط».
  static const familyBody =
      'هذه الميزة لصاحب البطاقة وحده. تواصل معنا على واتساب لتعرف كيف تحصل على بطاقتك الخاصة.';

  /// The message typed for a visitor.
  static const visitorMessage = 'مرحباً، كيف أحصل على بطاقة JOVX؟';

  /// The message typed for a family member.
  static const familyMessage =
      'مرحباً، أنا فرد ضمن عائلة في JOVX وأريد بطاقتي الخاصة، كيف أحصل عليها؟';

  /// WhatsApp did not open, or administration has set no number yet.
  static const unavailable = 'تعذر فتح واتساب الآن. حاول مرة ثانية بعد قليل.';
}
