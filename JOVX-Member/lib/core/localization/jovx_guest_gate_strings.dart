/// Words of the visitor's gate: the one sheet every member-only action opens
/// for a signed-out visitor, the card tab's invitation and the guest profile's
/// extra button (Arabic, RTL).
abstract final class JovxGuestGateStrings {
  /// Title of the shared sheet.
  static const sheetTitle = 'هذه الميزة للأعضاء';

  /// One sentence about what membership gives.
  static const sheetBody =
      'العضوية تفتح لك البطاقة والنقاط والتوفير والمفضلة والتقييمات. '
      'فعّل بطاقتك أو سجّل الدخول للاستفادة منها.';

  /// Opens the card activation screen.
  static const activateCard = 'فعّل بطاقتك';

  /// Opens the sign-in screen.
  static const signIn = 'سجّل الدخول';

  /// Title of the card tab's invitation.
  static const cardInviteTitle = 'بطاقة JOVX بانتظارك';

  /// Text of the card tab's invitation.
  static const cardInviteBody =
      'بطاقة العضوية تمنحك خصومات عند الشركاء وتجمع لك النقاط وتحسب توفيرك. '
      'فعّل بطاقتك الآن أو سجّل الدخول إن كنت عضواً.';

  /// Shown instead of the card code when the account signs out under the sheet.
  static const cardSheetSignedOut = 'سجّل دخولك لعرض رمز بطاقتك';

  /// Tooltip of a heart that a visitor cannot use.
  static const heartTooltip = 'المفضلة للأعضاء';

  // The guest's profile page.
  static const profileTitle = 'أنت تستخدم التطبيق كزائر';
  static const profileBody =
      'تقدر تستكشف الشركاء والعروض والمتجر. سجّل الدخول لتظهر بطاقتك وتوفيرك ونقاطك وخدمة العملاء.';
  static const profileSignIn = 'تسجيل الدخول أو تفعيل البطاقة';
  static const profilePrivacyTitle = 'الخصوصية والشروط';
  static const profilePrivacySubtitle = 'سياسة الخصوصية وشروط الاستخدام';
  static const profileSupportTitle = 'خدمة العملاء';
  static const profileSupportSubtitle = 'المحادثات متاحة بعد تسجيل الدخول';
  static const supportDialogBody =
      'حتى نحافظ على المحادثة ونربط الردود بصاحبها، خدمة العملاء داخل التطبيق متاحة بعد تسجيل الدخول أو تفعيل بطاقة JOVX.';
  static const supportDialogContinue = 'متابعة كزائر';
}
