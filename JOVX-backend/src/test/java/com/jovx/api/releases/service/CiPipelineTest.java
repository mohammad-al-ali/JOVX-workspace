package com.jovx.api.releases.service;

import static org.junit.jupiter.api.Assertions.*;

import java.util.UUID;
import org.junit.jupiter.api.Test;

class CiPipelineTest {
  private static final String SECRET = "k".repeat(40);
  private static final String ACTOR = "7b0c2f4e-3d2a-4a53-9c1e-5a8d0d6f1a11";

  @Test
  void missingTokenOrActorSwitchesThePipelineOffAndAcceptsNothing() {
    for (var pipeline :
        new CiPipeline[] {
          new CiPipeline(null, null), new CiPipeline("", ""), new CiPipeline("   ", ACTOR),
          new CiPipeline(SECRET, null), new CiPipeline(SECRET, "  ")
        }) {
      assertFalse(pipeline.configured());
      assertFalse(pipeline.accepts(""));
      assertFalse(pipeline.accepts(null));
      assertFalse(pipeline.accepts(SECRET));
    }
  }

  @Test
  void onlyTheExactSecretIsAccepted() {
    var pipeline = new CiPipeline("  " + SECRET + "\n", " " + ACTOR + " ");
    assertTrue(pipeline.configured());
    assertEquals(UUID.fromString(ACTOR), pipeline.actor());
    assertTrue(pipeline.accepts(SECRET));
    assertFalse(pipeline.accepts(SECRET + "k"));
    assertFalse(pipeline.accepts(SECRET.substring(1)));
    assertFalse(pipeline.accepts(SECRET.toUpperCase()));
    assertFalse(pipeline.accepts(""));
    assertFalse(pipeline.accepts(null));
  }

  @Test
  void aWeakSecretOrMalformedActorIsRefusedAtStartup() {
    assertThrows(
        IllegalStateException.class,
        () -> new CiPipeline("k".repeat(CiPipeline.MIN_TOKEN_LENGTH - 1), ACTOR));
    assertDoesNotThrow(() -> new CiPipeline("k".repeat(CiPipeline.MIN_TOKEN_LENGTH), ACTOR));
    assertThrows(IllegalStateException.class, () -> new CiPipeline(SECRET, "not-a-uuid"));
  }

  @Test
  void theSecretNeverAppearsInText() {
    assertFalse(new CiPipeline(SECRET, ACTOR).toString().contains(SECRET));
  }
}
