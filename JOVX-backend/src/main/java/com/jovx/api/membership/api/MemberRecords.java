package com.jovx.api.membership.api;

import java.time.Instant;
import java.util.Collection;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

/** For modules that keep their own data about members. Authorization belongs to the caller. */
public interface MemberRecords {
  /**
   * Call inside the transaction that will write for the member, before locking any row of the member or
   * the member's account: a deletion of this member waits until the transaction ends. False when the
   * account has no membership or has been deleted, and then nothing may be written.
   */
  boolean hold(UUID member);

  /** Member numbers of the given accounts that are members and not deleted. */
  Map<UUID, String> memberNumbers(Collection<UUID> accounts);

  /**
   * Members who can use their membership now: an active account, a running term, an assigned card that is not
   * suspended, and not deleted.
   */
  Set<UUID> currentCardHolders(Instant now);
}
