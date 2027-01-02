import 'jovx_field_strings.dart';
import '../../features/card/domain/card_claim_repository.dart';
import 'jovx_l10n.dart';

/// Words on the card sign-in screen, the first PIN included.
abstract final class JovxCardClaimStrings {
  static String get title => jovxL10n.cardClaimTitle;
  static String get signInTitle => jovxL10n.cardSignInTitle;

  // Scan step.
  static String get cameraPermissionHint =>
      jovxL10n.cardClaimCameraPermissionHint;
  static String get scanHint => jovxL10n.cardClaimScanHint;
  static String get typeCode => jovxL10n.cardClaimTypeCode;
  static String get rescan => jovxL10n.cardClaimRescan;

  static String get checking => jovxL10n.cardSignInChecking;
  static String get continueLabel => jovxL10n.cardClaimRecoveryContinue;

  // PIN step.
  static String get pinHeading => jovxL10n.cardSignInPinHeading;
  static String get pinIntro => jovxL10n.cardSignInPinIntro;
  static String get pinIntroActivated => jovxL10n.cardSignInPinIntroActivated;
  static String get doneHeading => jovxL10n.cardClaimDoneHeading;

  // The card cannot go on.
  static String get retry => jovxL10n.cardSignInRetry;
  static String get usePhone => jovxL10n.entryPhoneLogin;
  static String get suspendedUsePhone => jovxL10n.cardSignInSuspended;

  // Form step.
  static String get formHeading => jovxL10n.cardClaimFormHeading;
  static String get formIntro => jovxL10n.cardClaimFormIntro;
  static String get cardCodeLabel => jovxL10n.cardClaimCardCodeLabel;
  static String get phoneLabel => jovxL10n.cardClaimPhoneLabel;
  static String get pinLabel => jovxL10n.cardClaimPinLabel;
  static String get pinConfirmLabel => jovxL10n.cardClaimPinConfirmLabel;
  static String get submit => jovxL10n.cardClaimSubmit;
  static String get submitting => jovxL10n.cardClaimSubmitting;

  // Recovery step (an older membership only).
  static String get recoveryHeading => jovxL10n.cardClaimRecoveryHeading;
  static String get recoveryIntro => jovxL10n.cardClaimRecoveryIntro;
  static String get recoveryCopy => jovxL10n.cardClaimRecoveryCopy;
  static String get recoveryCopied => jovxL10n.cardClaimRecoveryCopied;
  static String get recoverySaved => jovxL10n.cardClaimRecoverySaved;
  static String get recoveryContinue => jovxL10n.cardClaimRecoveryContinue;
  static String get recoveryLeaveBlocked => jovxL10n.cardClaimRecoveryLeaveBlocked;
  static String get recoveryUnconfirmed => jovxL10n.cardClaimRecoveryUnconfirmed;

  /// The message for [problem]. [retryAfter] is the wait the server asked for.
  static String problem(CardClaimProblem problem, {Duration? retryAfter}) => switch (problem) {
        CardClaimProblem.unreadableCard => jovxL10n.cardClaimProblemUnreadableCard,
        CardClaimProblem.unknownCard => jovxL10n.cardSignInUnknownCard,
        CardClaimProblem.phoneMissing => jovxL10n.cardClaimProblemPhoneMissing,
        CardClaimProblem.phoneInvalid => JovxFieldStrings.phoneInvalid,
        CardClaimProblem.pinFormat => jovxL10n.cardClaimProblemPinFormat,
        CardClaimProblem.pinMismatch => jovxL10n.cardClaimProblemPinMismatch,
        CardClaimProblem.rejected => jovxL10n.cardClaimProblemRejected,
        CardClaimProblem.invalidRequest => jovxL10n.cardClaimProblemInvalidRequest,
        CardClaimProblem.weakPin => jovxL10n.cardClaimProblemWeakPin,
        CardClaimProblem.suspended => jovxL10n.cardClaimProblemSuspended,
        CardClaimProblem.alreadyClaimed => jovxL10n.cardClaimProblemAlreadyClaimed,
        CardClaimProblem.tooLarge => jovxL10n.cardClaimProblemTooLarge,
        CardClaimProblem.rateLimited => retryAfter == null
            ? jovxL10n.cardClaimProblemRateLimited
            : jovxL10n.cardClaimProblemRateLimitedAfter(_minutes(retryAfter)),
        CardClaimProblem.network => jovxL10n.cardClaimProblemNetwork,
        CardClaimProblem.unknown => jovxL10n.cardClaimProblemUnknown,
      };

  static int _minutes(Duration wait) => (wait.inSeconds / 60).ceil().clamp(1, 1440);
}
