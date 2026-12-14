package com.jovx.api.security.api;

import com.fasterxml.jackson.annotation.JsonProperty;
import java.time.Instant;
import java.util.UUID;

/**
 * The answer of every sign-in: {@code POST /api/v1/auth/login}, {@code /auth/refresh} and the sign-in by
 * printed card. One type, so the app reads one JSON shape whichever way the member came in.
 * The tokens never reach a log: both records redact themselves in {@code toString}.
 */
public record LoginResult(boolean ok, AccountView account, TokenPair session) {
    @Override public String toString() { return "LoginResult[tokens redacted]"; }

    public record AccountView(UUID id, String role) { }

    public record TokenPair(@JsonProperty("access_token") String accessToken, @JsonProperty("refresh_token") String refreshToken,
        @JsonProperty("expires_in") long expiresIn, @JsonProperty("expires_at") long expiresAt,
        @JsonProperty("token_type") String tokenType, @JsonProperty("refresh_expires_at") Instant refreshExpiresAt) {
        @Override public String toString() { return "TokenPair[redacted]"; }
    }
}
