import 'jovx_l10n.dart';

/// Texts of the member's answer to a cancellation request (Arabic, RTL).
abstract final class JovxCancellationStrings {
  static String get title => jovxL10n.cancellationTitle;
  static String get explanation =>
      jovxL10n.cancellationExplanation;
  static String get reason => jovxL10n.cancellationReason;
  static String get seller => jovxL10n.cancellationSeller;
  static String get buyer => jovxL10n.cancellationBuyer;
  static String get date => jovxL10n.cancellationDate;
  static String get paid => jovxL10n.cancellationPaid;
  static String get saving => jovxL10n.cancellationSaving;
  static String get points => jovxL10n.cancellationPoints;
  static String hoursLeft(int hours) => jovxL10n.cancellationHoursLeft(hours);
  static String get lessThanHour => jovxL10n.cancellationLessThanHour;

  static String get accept => jovxL10n.cancellationAccept;
  static String get reject => jovxL10n.cancellationReject;
  static String get acceptTitle => jovxL10n.cancellationAcceptTitle;
  static String get acceptBody => jovxL10n.cancellationAcceptBody;
  static String get rejectTitle => jovxL10n.cancellationRejectTitle;
  static String get rejectBody => jovxL10n.cancellationRejectBody;
  static String get accepted => jovxL10n.cancellationAccepted;
  static String get rejected => jovxL10n.cancellationRejected;
  static String get retry => jovxL10n.commonRetry;
  static String get currency => jovxL10n.commonCurrencySyp;

  static Map<String, String> get errors => <String, String>{
    'CANCEL_REQUEST_NOT_FOUND': jovxL10n.cancellationErrorsCancelRequestNotFound,
    'CANCEL_REQUEST_CLOSED': jovxL10n.cancellationErrorsCancelRequestClosed,
    'CANCEL_REQUEST_EXPIRED': jovxL10n.cancellationErrorsCancelRequestExpired,
    'INSUFFICIENT_MEMBER_POINTS': jovxL10n.cancellationErrorsInsufficientMemberPoints,
    'AUTH_REQUIRED': jovxL10n.cancellationErrorsAuthRequired,
    'NETWORK_ERROR': jovxL10n.cancellationErrorsNetworkError,
  };
  static String get unknownError => jovxL10n.cancellationUnknownError;
}
