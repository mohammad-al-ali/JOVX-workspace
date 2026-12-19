package com.jovx.api.rewards.api;

import java.time.Instant;
import java.util.UUID;

/**
 * The points store's part of deleting a member account. Reservations, pickup scans and the audit log stay as history:
 * they carry no name or phone once the free-text cancellation reasons are removed. The caller owns the transaction.
 */
public interface RewardsErasure {
  /**
   * Closes every READY reservation of the member (CANCELLED without an administrator, the points are not returned:
   * they are forfeited with the account), returns each piece to its product's stock, removes the free-text
   * cancellation reasons of all the member's reservations and deletes the member's pickup scans that no delivery
   * refers to.
   *
   * <p>Call it BEFORE the points are forfeited: it locks reservations, then products, and the points account comes
   * last, as everywhere in this module.
   */
  void eraseMember(UUID memberAccount, Instant now);
}
