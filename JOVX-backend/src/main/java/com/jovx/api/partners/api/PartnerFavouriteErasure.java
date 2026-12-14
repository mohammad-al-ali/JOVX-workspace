package com.jovx.api.partners.api;

import java.util.UUID;

/** The partners' part of deleting a member account or closing a family account. Authorization belongs to the caller. */
public interface PartnerFavouriteErasure {
  /**
   * Removes every partner the account marked as a favourite. The caller owns the transaction and already holds the
   * account (its row lock), so the account cannot mark another meanwhile.
   */
  void eraseAccount(UUID account);
}
