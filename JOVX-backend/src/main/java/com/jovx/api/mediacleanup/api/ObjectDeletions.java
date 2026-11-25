package com.jovx.api.mediacleanup.api;

import java.time.Instant;

/** Removal of stored objects that nothing refers to any more. Only pass keys that will never be used again. */
public interface ObjectDeletions {
  /**
   * Inside the transaction that stops using the object: remembers that it must be removed, so a rolled-back
   * change records nothing. Follow with {@link #deleteNow} after the commit.
   */
  void schedule(String key, Instant now);

  /**
   * Outside any transaction: tries to remove the object at once. Never fails; an object that could not be
   * removed (also when image storage is not configured) stays recorded and is retried later.
   */
  void deleteNow(String key);
}
