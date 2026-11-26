package com.jovx.api.memberlocation.api;

import java.util.UUID;

/** The saved location's part of deleting a member account. Authorization belongs to the caller. */
public interface LocationErasure {
  /**
   * Removes the member's saved location. The caller owns the transaction and already holds the member's
   * deletion lock, so no location can be saved meanwhile.
   */
  void eraseMember(UUID memberAccount);
}
