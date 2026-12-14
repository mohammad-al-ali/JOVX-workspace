package com.jovx.api.security.api;

/**
 * A new PIN was refused by the owner's weak-PIN policy. Carries no PIN: neither the message nor any field
 * may ever hold what the person typed. The web layer answers it as HTTP 400 {@link #CODE}.
 */
public final class WeakPinException extends RuntimeException {
    /** The API error code the client sees; distinct from INVALID_REQUEST, which is a malformed PIN. */
    public static final String CODE = "PIN_TOO_WEAK";

    public WeakPinException() {
        super(CODE);
    }
}
