package com.jovx.api.membership.api;

import java.util.Collection;
import java.util.Map;
import java.util.UUID;

/**
 * What the family accounts' purchases gave their card holder in points. Implemented by sales, which owns the
 * sales; membership asks for it when it shows the holder's family list.
 */
public interface FamilyPoints {
  /**
   * For each family account the points its completed purchases with this holder's card credited to the
   * holder's balance (cancelled sales excluded, as the points ledger takes them back). An account without
   * purchases is absent from the result.
   */
  Map<UUID, Long> earnedFor(UUID holder, Collection<UUID> familyAccounts);
}
