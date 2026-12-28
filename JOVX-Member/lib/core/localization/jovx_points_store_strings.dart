import '../utils/jovx_currency.dart';
import 'jovx_l10n.dart';

/// Words of the points store («متجر النقاط») and «حجوزاتي» (Arabic, RTL).
///
/// Rules and refusals are stated by the server; the lines here only phrase what
/// the server decided.
abstract final class JovxPointsStoreStrings {
  static String get title => jovxL10n.pointsStoreTitle;
  static String get myReservations => jovxL10n.pointsStoreMyReservations;

  /// The points page: the balance, with the ways into the store and «حجوزاتي».
  static String get pointsPageTitle => jovxL10n.pointsStorePointsPageTitle;
  static String get pointsPageHeadline => jovxL10n.pointsStorePointsPageHeadline;

  // Entry card on the points page.
  static String get entrySubtitle => jovxL10n.pointsStoreEntrySubtitle;
  static String get myReservationsSubtitle => jovxL10n.pointsStoreMyReservationsSubtitle;

  // Balance.
  static String get balanceLabel => jovxL10n.pointsStoreBalanceLabel;
  static String points(int n) => jovxL10n.pointsStorePoints(JovxCurrency.formatNumber(n));

  // What a visitor and a family member are told: they see the products only.
  static String get familyViewerNote => jovxL10n.pointsStoreFamilyViewerNote;
  static String get visitorViewerNote =>
      jovxL10n.pointsStoreVisitorViewerNote;

  // A product.
  static String get reserve => jovxL10n.pointsStoreReserve;
  static String get enoughPoints => jovxL10n.pointsStoreEnoughPoints;
  static String remaining(int n) => jovxL10n.pointsStoreRemaining(points(n));
  static String get reserving => jovxL10n.pointsStoreReserving;
  static String get pickupPlace => jovxL10n.pointsStorePickupPlace;
  static String pickupMonths(int m) => switch (m) {
    1 => jovxL10n.pointsStorePickupMonths1,
    2 => jovxL10n.pointsStorePickupMonths2,
    <= 10 => jovxL10n.pointsStorePickupMonths10(m),
    _ => jovxL10n.pointsStorePickupMonthsOther(m),
  };

  // Confirmation before the points are spent.
  static String get confirmTitle => jovxL10n.pointsStoreConfirmTitle;
  static String confirmBody(String name, int price, String place) =>
      jovxL10n.pointsStoreConfirmBody(price, name, place);
  /// Its own line in the confirmation: what happens to the points if the piece is not collected.
  static String get confirmNoRefund => jovxL10n.pointsStoreConfirmNoRefund;
  static String get confirmAction => jovxL10n.pointsStoreConfirmAction;
  static String get confirmCancel => jovxL10n.commonBack;

  // After a reservation.
  static String get reservedTitle => jovxL10n.pointsStoreReservedTitle;
  static String reservedBody(String name) => jovxL10n.pointsStoreReservedBody(name);
  static String get lastDay => jovxL10n.pointsStoreLastDay;
  static String get pointsPaid => jovxL10n.pointsStorePointsPaid;
  static String get okay => jovxL10n.pointsStoreOkay;

  // Pickup, stated where the reservation is shown.
  static String get pickupNote =>
      jovxL10n.pointsStorePickupNote;

  // Reservation states.
  static String get statusReady => jovxL10n.pointsStoreStatusReady;
  static String get statusDelivered => jovxL10n.pointsStoreStatusDelivered;
  static String get statusExpired => jovxL10n.pointsStoreStatusExpired;
  static String get statusCancelled => jovxL10n.pointsStoreStatusCancelled;
  static String get statusUnknown => jovxL10n.pointsStoreStatusUnknown;
  static String cancelReason(String reason) => jovxL10n.pointsStoreCancelReason(reason);
  static String deliveredOn(String date) => jovxL10n.pointsStoreDeliveredOn(date);
  static String expiredOn(String date) => jovxL10n.pointsStoreExpiredOn(date);
  static String cancelledOn(String date) => jovxL10n.pointsStoreCancelledOn(date);
  static String reservedOn(String date) => jovxL10n.pointsStoreReservedOn(date);

  // Lists.
  static String get emptyTitle => jovxL10n.pointsStoreEmptyTitle;
  static String get emptyBody => jovxL10n.pointsStoreEmptyBody;
  static String get reservationsEmptyTitle => jovxL10n.pointsStoreReservationsEmptyTitle;
  static String get reservationsEmptyBody => jovxL10n.pointsStoreReservationsEmptyBody;
  static String get loadFailedTitle => jovxL10n.pointsStoreLoadFailedTitle;
  static String get reservationsLoadFailedTitle => jovxL10n.pointsStoreReservationsLoadFailedTitle;
  static String get retry => jovxL10n.commonRetry;
  static String get loadMore => jovxL10n.pointsStoreLoadMore;
  static String get moreFailed => jovxL10n.pointsStoreMoreFailed;
  static String get browseStore => jovxL10n.pointsStoreBrowseStore;

  /// The Arabic text for a failure code of a list request.
  static String loadError(String code) => switch (code) {
    'AUTH_REQUIRED' || 'INVALID_SESSION' => jovxL10n.pointsStoreLoadErrorAuthRequired,
    'NETWORK_ERROR' => jovxL10n.pointsStoreLoadErrorNetworkError,
    'NETWORK_TIMEOUT' => jovxL10n.errorSlowConnection,
    _ => jovxL10n.pointsStoreLoadErrorOther,
  };

  /// The Arabic text for the server's refusal of a reservation.
  static String reserveError(String code) => switch (code) {
    'REWARD_FAMILY_NOT_ALLOWED' || 'FORBIDDEN' => jovxL10n.pointsStoreReserveErrorRewardFamilyNotAllowed,
    'REWARD_PRODUCT_NOT_FOUND' => jovxL10n.pointsStoreReserveErrorRewardProductNotFound,
    'REWARD_OUT_OF_STOCK' => jovxL10n.pointsStoreReserveErrorRewardOutOfStock,
    'INSUFFICIENT_POINTS' => jovxL10n.pointsStoreReserveErrorInsufficientPoints,
    'MEMBERSHIP_EXPIRED' => jovxL10n.pointsStoreReserveErrorMembershipExpired,
    'CARD_NOT_ACTIVE' => jovxL10n.pointsStoreReserveErrorCardNotActive,
    'REQUEST_ID_REUSED' => jovxL10n.pointsStoreReserveErrorRequestIdReused,
    'AUTH_REQUIRED' || 'INVALID_SESSION' => jovxL10n.pointsStoreReserveErrorAuthRequired,
    'NETWORK_ERROR' => jovxL10n.pointsStoreReserveErrorNetworkError,
    'NETWORK_TIMEOUT' => jovxL10n.pointsStoreReserveErrorNetworkTimeout,
    'RATE_LIMITED' => jovxL10n.pointsStoreReserveErrorRateLimited,
    _ => jovxL10n.pointsStoreReserveErrorOther,
  };
}
