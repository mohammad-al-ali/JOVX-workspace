package com.jovx.api.rewards.service;

import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.security.api.ErasedAccounts;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/**
 * The member-level locks of the module's lock order (see {@code RewardsRepository}), for the flows that act on a member
 * who is not the signed-in account: the administration's cancellation, the expiry and reminder jobs, and the hand-over.
 * Taken before any reservation or product row, in a transaction the caller owns, and held until it ends.
 */
@Component
@Profile("local-postgres")
class RewardMemberLocks {
  private final MemberRecords members;
  private final ErasedAccounts erased;

  RewardMemberLocks(MemberRecords members, ErasedAccounts erased) {
    this.members = members;
    this.erased = erased;
  }

  /**
   * The member's advisory lock (shared: an account deletion of the member waits for this transaction, or this waits
   * for it), then the member's account row (KEY SHARE), which the notice at the end of the flow needs anyway. False
   * when the member has no membership or the account has been erased: nothing may be written for them.
   */
  boolean hold(UUID member) {
    boolean present = members.hold(member);
    return !erased.erased(member) && present;
  }

  /**
   * Only the account row (KEY SHARE), for a flow whose advisory lock was taken another way (the hand-over's
   * {@code MemberScans.holdForSale}). The answer is not needed there: an erased member has no READY reservation, so the
   * delivery is refused by the reservation's state.
   */
  void lockAccountRow(UUID member) {
    erased.erased(member);
  }
}
