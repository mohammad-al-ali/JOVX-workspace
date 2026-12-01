package com.jovx.api.membership.api;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Who shares one membership card: the card holder and the family accounts the holder created.
 * Authorization belongs to the caller.
 */
public interface Households {
  /**
   * The household of a card holder or of a family account that has not been removed. Empty for any other
   * account, and once the holder's membership is deleted.
   */
  Optional<Household> of(UUID account);

  /** familyAccounts: the accounts that take a family slot now, oldest first. */
  record Household(UUID holder, List<UUID> familyAccounts) {
    public Household {
      familyAccounts = List.copyOf(familyAccounts);
    }

    /** The holder and every family account. */
    public int size() {
      return 1 + familyAccounts.size();
    }
  }
}
