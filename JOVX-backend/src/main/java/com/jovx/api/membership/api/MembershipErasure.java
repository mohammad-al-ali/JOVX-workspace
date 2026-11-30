package com.jovx.api.membership.api;

import java.time.Instant;
import java.util.Collection;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/** Membership's part of deleting a member account. Authorization belongs to the caller. */
public interface MembershipErasure {
  /**
   * First step, before any row of the member is locked: waits for sales, renewals and PIN resets of
   * this member that are running, and holds new ones until the caller's transaction ends.
   */
  void lockForErasure(UUID member);

  /**
   * Inside the caller's transaction and before the account is erased: removes the birth date and picture
   * reference, records the stored picture for removal, ends the term, retires the card for good, removes QR
   * tokens, closes every family account the member created (their names, phones, credentials and
   * notifications go) and hides the membership from every later operation. Payments and the audit trail stay.
   *
   * @return the stored picture's key, to pass to {@link #discardPicture} after the commit
   */
  Optional<String> erase(UUID member, UUID actor, Instant now);

  /** Call after the commit to remove the picture at once. Never fails: a failed removal is retried later. */
  void discardPicture(String key);

  /** Member numbers of the given accounts that are members and not deleted. */
  Map<UUID, String> memberNumbers(Collection<UUID> accounts);
}
