package com.jovx.api.notifications.api;

import java.util.UUID;

/** Removes everything notifications keeps about a deleted account. The caller owns the transaction. */
public interface NotificationErasure {
  /**
   * Inbox, pending and sent pushes, device tokens, mutes and push settings. Call after the account is marked
   * deleted.
   */
  void eraseAccount(UUID account);
}
