package com.jovx.api.security.internal.sessions;

import com.jovx.api.security.api.WeakPinException;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;

public final class AuthFailure extends RuntimeException {
    private final int status;
    private final String code;
    private final long retrySeconds;
    public AuthFailure(int status, String code) { this(status, code, 0); }
    public AuthFailure(int status, String code, long retrySeconds) {
        super(code); this.status = status; this.code = code; this.retrySeconds = retrySeconds;
    }
    public int status() { return status; }
    public String code() { return code; }
    public long retrySeconds() { return retrySeconds; }
    public static AuthFailure invalid() { return new AuthFailure(401, "INVALID_CREDENTIALS"); }

    /**
     * For flows that must finish their own checks before answering: what the creation policy says about a
     * well-formed new PIN, as a failure to return later. Null when the PIN is acceptable. The PIN is not kept.
     */
    public static AuthFailure weakPinOrNull(String newPin) {
        try {
            SixDigitPinEncoder.validateForCreation(newPin);
            return null;
        } catch (WeakPinException ex) {
            return new AuthFailure(400, WeakPinException.CODE);
        }
    }
}
