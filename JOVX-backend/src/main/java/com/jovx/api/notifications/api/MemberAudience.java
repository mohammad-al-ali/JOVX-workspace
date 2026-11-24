package com.jovx.api.notifications.api;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Who receives an administration message addressed to members. Implemented by membership, so
 * notifications never depends on it (the dependency points from membership to this port).
 */
public interface MemberAudience {
  /** Accounts of members whose membership is current at {@code now}. */
  List<UUID> activeMemberAccounts(Instant now);
}
