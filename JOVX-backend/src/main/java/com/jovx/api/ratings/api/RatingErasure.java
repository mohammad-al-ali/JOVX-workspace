package com.jovx.api.ratings.api;

import java.util.UUID;

/** Ratings' part of deleting a member account or closing a family account. Authorization belongs to the caller. */
public interface RatingErasure {
  /**
   * Removes every rating the account gave, with its moderation history. The caller owns the transaction and already
   * holds the account (its row lock), so the account cannot rate meanwhile.
   */
  void eraseAccount(UUID account);
}
