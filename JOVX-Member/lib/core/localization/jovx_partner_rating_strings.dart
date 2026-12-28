import 'jovx_l10n.dart';

/// Texts of the partner ratings section, badge and rating form (Arabic, RTL).
abstract final class JovxPartnerRatingStrings {
  static String get sectionTitle => jovxL10n.partnerRatingSectionTitle;

  static String ratingsCount(int count) => switch (count) {
        1 => jovxL10n.partnerRatingRatingsCount1,
        2 => jovxL10n.partnerRatingRatingsCount2,
        <= 10 => jovxL10n.partnerRatingRatingsCount10(count),
        _ => jovxL10n.partnerRatingRatingsCountOther(count),
      };

  /// Read aloud for a row of stars.
  static String starsOutOfFive(String value) => jovxL10n.partnerRatingStarsOutOfFive(value);

  /// Read aloud for one star of the picker.
  static String pickStars(int stars) => switch (stars) {
        1 => jovxL10n.partnerRatingPickStars1,
        2 => jovxL10n.partnerRatingPickStars2,
        _ => jovxL10n.partnerRatingPickStarsOther(stars),
      };

  static String badgeLabel(String average, int count) => jovxL10n.partnerRatingBadgeLabel(average, ratingsCount(count));

  static String get emptyTitle => jovxL10n.partnerRatingEmptyTitle;
  static String get emptySubtitle => jovxL10n.partnerRatingEmptySubtitle;
  static String get emptyOwnerSubtitle => jovxL10n.partnerRatingEmptyOwnerSubtitle;

  static String get loadFailed => jovxL10n.partnerRatingLoadFailed;
  static String get unavailable => jovxL10n.partnerRatingUnavailable;
  static String get retry => jovxL10n.commonRetry;
  static String get loadMore => jovxL10n.partnerRatingLoadMore;
  static String get loadMoreFailed => jovxL10n.partnerRatingLoadMoreFailed;

  static String get rate => jovxL10n.partnerRatingRate;
  static String get editRating => jovxL10n.partnerRatingEditRating;
  static String get hiddenByAdministration => jovxL10n.partnerRatingHiddenByAdministration;

  static String get formTitleNew => jovxL10n.partnerRatingFormTitleNew;
  static String get formTitleEdit => jovxL10n.partnerRatingFormTitleEdit;
  static String get pickStarsHint => jovxL10n.partnerRatingPickStarsHint;
  static String get reasonTitle => jovxL10n.partnerRatingReasonTitle;
  static String get reasonTitleOptional => jovxL10n.partnerRatingReasonTitleOptional;
  static String get reasonsLoadFailed => jovxL10n.partnerRatingReasonsLoadFailed;
  static String get noReasonsAvailable => jovxL10n.partnerRatingNoReasonsAvailable;
  static String get submit => jovxL10n.partnerRatingSubmit;
  static String get saveEdit => jovxL10n.partnerRatingSaveEdit;
  static String get saved => jovxL10n.partnerRatingSaved;

  static String get errorInvalidStars => jovxL10n.partnerRatingErrorInvalidStars;
  static String get errorReasonRequired => jovxL10n.partnerRatingErrorReasonRequired;
  static String get errorUnknownReason => jovxL10n.partnerRatingErrorUnknownReason;
  static String get errorPartnerNotFound => jovxL10n.partnerRatingErrorPartnerNotFound;
  static String get errorPartnerNotActive => jovxL10n.partnerRatingErrorPartnerNotActive;
  static String get errorRatingNotFound => jovxL10n.partnerRatingErrorRatingNotFound;
  static String get errorAuthRequired => jovxL10n.partnerRatingErrorAuthRequired;
  static String get errorForbidden => jovxL10n.partnerRatingErrorForbidden;
  static String get errorNetwork => jovxL10n.partnerRatingErrorNetwork;
  static String get errorRateLimited => jovxL10n.partnerRatingErrorRateLimited;
  static String get errorGeneric => jovxL10n.partnerRatingErrorGeneric;

  // The partner's own ratings card ("my ratings").
  static String get ownTitle => jovxL10n.partnerRatingOwnTitle;
  static String get ownEmptyTitle => jovxL10n.partnerRatingOwnEmptyTitle;
  static String get ownEmptySubtitle => jovxL10n.partnerRatingOwnEmptySubtitle;
  static String get ownLoadFailed => jovxL10n.partnerRatingOwnLoadFailed;
  static String get ownSignedOut => jovxL10n.partnerRatingOwnSignedOut;
  static String get ownForbidden => jovxL10n.partnerRatingOwnForbidden;
  static String get ownPartnerNotFound => jovxL10n.partnerRatingOwnPartnerNotFound;
}
