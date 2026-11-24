package com.jovx.api.releases.service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.UUID;

/**
 * How the release pipeline identifies itself: a shared secret, plus the existing account its
 * releases are recorded under. Leaving either blank switches the pipeline endpoint off.
 */
public final class CiPipeline {
  static final int MIN_TOKEN_LENGTH = 32;
  private final byte[] expected;
  private final UUID actor;

  public CiPipeline(String configuredToken, String configuredActorId) {
    String token = configuredToken == null ? "" : configuredToken.strip();
    String actorId = configuredActorId == null ? "" : configuredActorId.strip();
    if (!token.isEmpty() && token.length() < MIN_TOKEN_LENGTH)
      throw new IllegalStateException("RELEASE_CI_TOKEN must be at least " + MIN_TOKEN_LENGTH + " characters");
    try {
      actor = actorId.isEmpty() ? null : UUID.fromString(actorId);
    } catch (IllegalArgumentException e) {
      throw new IllegalStateException("RELEASE_CI_ACTOR_ID must be an account id (UUID)");
    }
    expected = token.getBytes(StandardCharsets.UTF_8);
  }

  public boolean configured() {
    return expected.length > 0 && actor != null;
  }

  /** Constant-time comparison; never true when the pipeline is not configured. */
  public boolean accepts(String presentedToken) {
    if (!configured() || presentedToken == null) return false;
    return MessageDigest.isEqual(expected, presentedToken.getBytes(StandardCharsets.UTF_8));
  }

  /** The account pipeline releases are recorded under; null when not configured. */
  public UUID actor() {
    return actor;
  }

  @Override
  public String toString() {
    return "CiPipeline[redacted]";
  }
}
