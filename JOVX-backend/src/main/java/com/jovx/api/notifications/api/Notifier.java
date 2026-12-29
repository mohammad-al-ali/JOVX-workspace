package com.jovx.api.notifications.api;

import java.time.Instant;
import java.util.Map;
import java.util.UUID;

/**
 * Raises a notification for one account inside the CALLER's transaction: the inbox row and the push
 * outbox row commit or roll back with the business change; the push itself is sent after commit.
 * A kind switched off by SUPER_ADMIN is silently skipped.
 */
public interface Notifier {
  /** Member: a purchase receipt (decision 15). data: saleId. */
  String SALE_RECEIPT = "SALE_RECEIPT";
  /** Member: a partner asks to cancel a purchase. data: saleId, cancellationId. */
  String SALE_CANCEL_REQUESTED = "SALE_CANCEL_REQUESTED";
  /** Partner: the member accepted or rejected a cancellation. data: saleId. */
  String SALE_CANCEL_RESULT = "SALE_CANCEL_RESULT";
  /** Partner: the wallet is below the threshold (daily, 9:00 Damascus). */
  String LOW_BALANCE = "LOW_BALANCE";
  /** Partner: a top-up or refund request was approved or rejected. data: requestId. */
  String WALLET_REQUEST_RESULT = "WALLET_REQUEST_RESULT";
  /** Partner: a product was approved, rejected or hidden. data: productId. */
  String PRODUCT_REVIEWED = "PRODUCT_REVIEWED";
  /** Partner (owner): administration approved or rejected a store's new logo. data: storeId. */
  String STORE_LOGO_REVIEWED = "STORE_LOGO_REVIEWED";
  /** Partner: a message from administration. data: messageId. */
  String ADMIN_MESSAGE = "ADMIN_MESSAGE";
  /** Member: a membership was sold or renewed. */
  String MEMBERSHIP_RENEWED = "MEMBERSHIP_RENEWED";
  /** Member: the term ends in 7 days or today (10:00 Damascus). */
  String MEMBERSHIP_EXPIRING = "MEMBERSHIP_EXPIRING";
  /** Member (card holder): administration removed one of the family accounts. */
  String FAMILY_ACCOUNT_REMOVED = "FAMILY_ACCOUNT_REMOVED";
  /** Member: a message from administration. data: messageId. */
  String MEMBER_MESSAGE = "MEMBER_MESSAGE";
  /** Member: support answered a ticket; carries none of its text. data: ticketId. */
  String SUPPORT_REPLY = "SUPPORT_REPLY";

  /** Partner (owner): a member rated the partner, or changed the stars of a rating. data: partnerId, ratingId, stars. */
  String PARTNER_RATED = "PARTNER_RATED";

  /** Member or family account: a phone was enrolled for offline card codes. */
  String OFFLINE_DEVICE_ENROLLED = "OFFLINE_DEVICE_ENROLLED";

  /** Member (card holder): a points store reservation was made; names the pickup place and the last day. data: reservationId. */
  String REWARD_RESERVED = "REWARD_RESERVED";
  /** Member: one reminder, three days before the last day to collect a reservation. data: reservationId. */
  String REWARD_REMINDER = "REWARD_REMINDER";
  /** Member: the collection period ended; the piece went back to the store and the points are not returned. data: reservationId. */
  String REWARD_EXPIRED = "REWARD_EXPIRED";
  /** Member: staff handed the reservation over. data: reservationId. */
  String REWARD_DELIVERED = "REWARD_DELIVERED";
  /** Member: administration cancelled the reservation and returned the points. data: reservationId. */
  String REWARD_CANCELLED = "REWARD_CANCELLED";

  /** Administration (support.manage): a member wrote in a ticket. data: ticketId. */
  String ADMIN_SUPPORT_MESSAGE = "ADMIN_SUPPORT_MESSAGE";
  /** Administration (partner.create): a registered partner waits for activation. data: partnerId. */
  String ADMIN_PARTNER_PENDING = "ADMIN_PARTNER_PENDING";
  /** Administration (account.deletion.manage): a member asked to delete the account. data: requestId. */
  String ADMIN_DELETION_REQUESTED = "ADMIN_DELETION_REQUESTED";
  /** Administration (member.manage): a member asked to renew the membership. data: requestId. */
  String ADMIN_RENEWAL_REQUESTED = "ADMIN_RENEWAL_REQUESTED";
  /** Administration (wallet.manage): a partner asked for a wallet top-up. data: requestId. */
  String ADMIN_TOPUP_REQUESTED = "ADMIN_TOPUP_REQUESTED";
  /** Administration (wallet.manage): a partner asked to return wallet points. data: requestId. */
  String ADMIN_REFUND_REQUESTED = "ADMIN_REFUND_REQUESTED";

  /** False when nothing was raised: the kind is switched off or the account is deleted. */
  boolean notify(UUID account, String kind, String title, String body, Map<String, String> data, Instant now);
}
