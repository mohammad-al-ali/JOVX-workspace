package com.jovx.api.common.storage;

import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

/**
 * One upload at a time per account, so a single caller cannot fill the shared image processor's waiting
 * line. Held in memory: per server instance and per owner of this object, empty after a restart.
 */
public final class UploadsInProgress {
  private final Set<UUID> accounts = ConcurrentHashMap.newKeySet();

  /** False while another upload of this account is running; every true must be followed by {@link #finish}. */
  public boolean tryStart(UUID account) {
    return accounts.add(account);
  }

  public void finish(UUID account) {
    accounts.remove(account);
  }
}
