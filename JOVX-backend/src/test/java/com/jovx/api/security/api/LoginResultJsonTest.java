package com.jovx.api.security.api;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;

import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.json.JsonMapper;

/** The JSON of every sign-in, pinned: the apps parse exactly this, whichever way the member came in. */
class LoginResultJsonTest {
  static final LoginResult RESULT = new LoginResult(true,
      new LoginResult.AccountView(UUID.fromString("11111111-2222-3333-4444-555555555555"), "MEMBER"),
      new LoginResult.TokenPair("access", "refresh", 86400, 1797240000L, "bearer", Instant.parse("2026-12-21T00:00:00Z")));

  @Test
  void theJsonIsThePinnedShape() throws Exception {
    assertEquals("{\"ok\":true,\"account\":{\"id\":\"11111111-2222-3333-4444-555555555555\",\"role\":\"MEMBER\"},"
        + "\"session\":{\"access_token\":\"access\",\"refresh_token\":\"refresh\",\"expires_in\":86400,\"expires_at\":1797240000,"
        + "\"token_type\":\"bearer\",\"refresh_expires_at\":\"2026-12-21T00:00:00Z\"}}",
        JsonMapper.builder().build().writeValueAsString(RESULT));
  }

  @Test
  void theTokensNeverReachALog() {
    assertFalse(RESULT.toString().contains("access"));
    assertFalse(RESULT.session().toString().contains("refresh"));
  }
}
