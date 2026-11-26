package com.jovx.api.sales.api;

import java.time.Instant;
import java.util.UUID;

/**
 * Sales' part of deleting a member account. Sales, lines and scans stay: they carry no name or phone.
 * The caller owns the transaction.
 */
public interface SalesErasure {
  /** Closes cancellation requests the member can no longer answer and removes their free-text reasons. */
  void eraseMember(UUID memberAccount, Instant now);
}
