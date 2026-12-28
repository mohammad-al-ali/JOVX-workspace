import 'jovx_l10n.dart';

/// Texts of membership renewal (owner decisions 2026-12-13), Arabic (RTL).
abstract final class JovxRenewalStrings {
  static String get title => jovxL10n.renewalTitle;
  static String get refresh => jovxL10n.renewalRefresh;
  static String get retry => jovxL10n.commonRetry;
  static String get loadFailed => jovxL10n.renewalLoadFailed;
  static String get confirmTitle => jovxL10n.renewalConfirmTitle;
  static String get confirmSend => jovxL10n.renewalConfirmSend;
  static String get back => jovxL10n.commonBack;
  static String get keepsDays => jovxL10n.renewalKeepsDays;
  static String get noAutomaticCharge => jovxL10n.renewalNoAutomaticCharge;
  static String get pending => jovxL10n.renewalPending;
  static String get approved => jovxL10n.renewalApproved;
  static String get rejected => jovxL10n.renewalRejected;
  static String get request => jovxL10n.renewalRequest;
  static String get requestAgain => jovxL10n.renewalRequestAgain;
  static String get sending => jovxL10n.renewalSending;
  static String get unavailable => jovxL10n.renewalUnavailable;
  static String get support => jovxL10n.renewalSupport;
  static String get contactOnWhatsApp => jovxL10n.renewalContactOnWhatsApp;

  static String months(int count) => switch (count) {
        1 => jovxL10n.renewalMonths1,
        2 => jovxL10n.renewalMonths2,
        <= 10 => jovxL10n.renewalMonths10(count),
        _ => jovxL10n.renewalMonthsOther(count),
      };
  static String price(String amount) => jovxL10n.renewalPrice(amount);
  static String currentEnd(String date) => jovxL10n.renewalCurrentEnd(date);
  static String previewEnd(String date) => jovxL10n.renewalPreviewEnd(date);
  static String approvedEnd(String date) => jovxL10n.renewalApprovedEnd(date);
  static String confirmBody(String months, String price) =>
      jovxL10n.renewalConfirmBody(months, price);
  static String whatsAppUnavailable(String phone) =>
      jovxL10n.renewalWhatsAppUnavailable(phone);

  static String error(String code) => switch (code) {
        'FORBIDDEN' => jovxL10n.renewalErrorForbidden,
        'MEMBER_NOT_FOUND' => jovxL10n.renewalErrorMemberNotFound,
        'RENEWAL_QUOTE_CHANGED' => jovxL10n.renewalErrorRenewalQuoteChanged,
        'PLAN_UNAVAILABLE' => jovxL10n.renewalErrorPlanUnavailable,
        'AUTH_REQUIRED' || 'INVALID_SESSION' => jovxL10n.renewalErrorAuthRequired,
        _ => jovxL10n.renewalErrorOther,
      };

  /// The ready message the member sends to the staff member who renews.
  static String message({
    required String name,
    required String memberNumber,
    required String phone,
    required String expiresAt,
  }) =>
      jovxL10n.renewalMessage(name, memberNumber, phone, expiresAt);
}
