package com.jovx.api.support.api;

import java.util.UUID;

/** Support's part of deleting a member account. Authorization belongs to the caller. */
public interface SupportErasure {
  /**
   * Removes the member's tickets with every message in them. The caller owns the transaction and already
   * holds the member's deletion lock, so no ticket or message can appear meanwhile.
   */
  void eraseMember(UUID memberAccount);
}
