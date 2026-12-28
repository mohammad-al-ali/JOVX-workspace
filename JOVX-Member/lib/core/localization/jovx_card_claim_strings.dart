import '../../features/card/domain/card_claim_repository.dart';
import 'jovx_l10n.dart';

/// Words on the card activation screen (first PIN with the physical card).
abstract final class JovxCardClaimStrings {
  static String get title => jovxL10n.cardClaimTitle;

  // Scan step.
  static String get cameraPermissionHint =>
      jovxL10n.cardClaimCameraPermissionHint;
  static String get scanHint => jovxL10n.cardClaimScanHint;
  static String get typeCode => jovxL10n.cardClaimTypeCode;
  static String get rescan => jovxL10n.cardClaimRescan;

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

  // Done step.
  static String get doneHeading => jovxL10n.cardClaimDoneHeading;
  static String get doneBody => jovxL10n.cardClaimDoneBody;
  static String get doneButton => jovxL10n.cardClaimDoneButton;

  /// The message for [problem]. [retryAfter] is the wait the server asked for.
  static String problem(CardClaimProblem problem, {Duration? retryAfter}) => switch (problem) {
        CardClaimProblem.unreadableCard => jovxL10n.cardClaimProblemUnreadableCard,
        CardClaimProblem.phoneMissing => jovxL10n.cardClaimProblemPhoneMissing,
        CardClaimProblem.pinFormat => jovxL10n.cardClaimProblemPinFormat,
        CardClaimProblem.pinMismatch => jovxL10n.cardClaimProblemPinMismatch,
        // One message for an unknown card and a wrong phone: it never says which.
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
