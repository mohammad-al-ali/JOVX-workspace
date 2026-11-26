package com.jovx.api.security.api;

import java.time.Duration;

/** The shared fixed-window limiter, for a module that bounds how often one caller may do something. */
public interface ActionLimits {
    /**
     * Takes one of {@code limit} places in the key's current window. Returns 0 when taken, otherwise the
     * seconds until the window ends; a refused call changes nothing. Inside a transaction on the application's
     * DataSource it joins it: a rollback returns the place, and other callers of the key wait for the end.
     * Outside one it commits at once. Only a digest of the key is stored.
     */
    long reserve(String key, int limit, Duration window);
}
