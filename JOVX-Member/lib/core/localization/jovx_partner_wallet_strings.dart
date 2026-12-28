import 'jovx_l10n.dart';

/// Texts of the partner's points wallet (Arabic, RTL).
abstract final class JovxPartnerWalletStrings {
  static String get title => jovxL10n.partnerWalletTitle;
  static String get balanceLabel => jovxL10n.partnerWalletBalanceLabel;
  static String get pointsUnit => jovxL10n.partnerWalletPointsUnit;
  static String get pointValue => jovxL10n.partnerWalletPointValue;
  static String held(String n) => jovxL10n.partnerWalletHeld(n);
  static String low(String threshold) => jovxL10n.partnerWalletLow(threshold);
  static String get frozen => jovxL10n.partnerWalletFrozen;
  static String get requestTopup => jovxL10n.partnerWalletRequestTopup;
  static String get requestRefund => jovxL10n.partnerWalletRequestRefund;
  static String get requestsTitle => jovxL10n.partnerWalletRequestsTitle;
  static String get requestsEmpty => jovxL10n.partnerWalletRequestsEmpty;
  static String get ledgerTitle => jovxL10n.partnerWalletLedgerTitle;
  static String get ledgerEmpty => jovxL10n.partnerWalletLedgerEmpty;
  static String get retry => jovxL10n.commonRetry;

  // Request sheet
  static String get topupTitle => jovxL10n.partnerWalletTopupTitle;
  static String get refundTitle => jovxL10n.partnerWalletRefundTitle;
  static String get topupHelp => jovxL10n.partnerWalletTopupHelp;
  static String get topupSendWhatsapp => jovxL10n.partnerWalletTopupSendWhatsapp;
  static String topupMessage(String partnerName, int points) =>
      jovxL10n.partnerWalletTopupMessage(partnerName, points);
  static String get topupSentNoWhatsapp =>
      jovxL10n.partnerWalletTopupSentNoWhatsapp;
  static String get topupSentWhatsappFailed =>
      jovxL10n.partnerWalletTopupSentWhatsappFailed;
  static String get topupNote => jovxL10n.partnerWalletTopupNote;
  static String get refundHelp => jovxL10n.partnerWalletRefundHelp;
  static String get amountLabel => jovxL10n.partnerWalletAmountLabel;
  static String get methodLabel => jovxL10n.partnerWalletMethodLabel;
  static String get refundMethodLabel => jovxL10n.partnerWalletRefundMethodLabel;
  static String get referenceLabel => jovxL10n.partnerWalletReferenceLabel;
  static String get noteLabel => jovxL10n.partnerWalletNoteLabel;
  static String get send => jovxL10n.partnerWalletSend;
  static String get sending => jovxL10n.partnerWalletSending;
  static String get cancel => jovxL10n.commonCancel;
  static String range(String min, String max) => jovxL10n.partnerWalletRange(min, max);
  static String moreThanBalance(String balance) => jovxL10n.partnerWalletMoreThanBalance(balance);
  static String get amountInvalid => jovxL10n.partnerWalletAmountInvalid;
  static String get topupSent => jovxL10n.partnerWalletTopupSent;
  static String get refundSent => jovxL10n.partnerWalletRefundSent;

  static Map<String, String> get methods => <String, String>{
    'cash': jovxL10n.partnerWalletMethodsCash,
    'transfer': jovxL10n.partnerWalletMethodsTransfer,
    'shamCash': jovxL10n.partnerWalletMethodsShamCash,
    'other': jovxL10n.partnerWalletMethodsOther,
  };

  static Map<String, String> get statuses => <String, String>{
    'pending': jovxL10n.partnerWalletStatusesPending,
    'approved': jovxL10n.partnerWalletStatusesApproved,
    'rejected': jovxL10n.partnerWalletStatusesRejected,
  };

  static Map<String, String> get kinds => <String, String>{
    'topupApproved': jovxL10n.partnerWalletKindsTopupApproved,
    'directTopup': jovxL10n.partnerWalletKindsDirectTopup,
    'refundHeld': jovxL10n.partnerWalletKindsRefundHeld,
    'refundReleased': jovxL10n.partnerWalletKindsRefundReleased,
    'salePoints': jovxL10n.partnerWalletKindsSalePoints,
    'salePointsReturned': jovxL10n.partnerWalletKindsSalePointsReturned,
    'other': jovxL10n.partnerWalletKindsOther,
  };

  static String reason(String text) => jovxL10n.partnerWalletReason(text);
  static String payout(String method) => jovxL10n.partnerWalletPayout(method);

  static Map<String, String> get errors => <String, String>{
    'TOPUP_OUT_OF_LIMITS': jovxL10n.partnerWalletErrorsTopupOutOfLimits,
    'INSUFFICIENT_BALANCE': jovxL10n.partnerWalletErrorsInsufficientBalance,
    'PARTNER_NOT_ACTIVE': jovxL10n.partnerWalletErrorsPartnerNotActive,
    'FORBIDDEN': jovxL10n.partnerWalletErrorsForbidden,
    'REQUEST_ID_REUSED': jovxL10n.partnerWalletErrorsRequestIdReused,
    'AUTH_REQUIRED': jovxL10n.partnerWalletErrorsAuthRequired,
    'NETWORK_ERROR': jovxL10n.partnerWalletErrorsNetworkError,
  };
  static String get loadFailed => jovxL10n.partnerWalletLoadFailed;
  static String get unknownError => jovxL10n.partnerWalletUnknownError;
}
