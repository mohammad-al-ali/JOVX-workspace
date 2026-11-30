package com.jovx.api.membership.model;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import org.junit.jupiter.api.Test;

/** The text of an offline card code: what the member app must produce byte for byte. */
class OfflineCodesTest {
  /** The contract's test vector, computed outside this code base (Python hmac/hashlib). */
  private static final byte[] SECRET = Base64.getUrlDecoder().decode("AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8");
  private static final String DEVICE = "0011223344556677";
  private static final long STEP = 59_500_000L;
  private static final String CODE = "JX3.ABEiM0RVZncDi-Xg8BVl_iiJ0MSqr-DbdJrXxg";

  @Test
  void theTestVectorOfTheContract() {
    assertEquals(STEP, OfflineCodes.step(Instant.ofEpochSecond(1_785_000_000L), Duration.ofSeconds(30)));
    assertEquals(STEP, OfflineCodes.step(Instant.ofEpochSecond(1_785_000_029L), Duration.ofSeconds(30)));
    assertEquals(CODE, OfflineCodes.code(SECRET, DEVICE, STEP));
    assertEquals(OfflineCodes.LENGTH, CODE.length());

    var claim = OfflineCodes.parse(CODE).orElseThrow();
    assertEquals(DEVICE, claim.deviceId());
    assertEquals(STEP, claim.step());
    assertTrue(OfflineCodes.matches(SECRET, claim));
  }

  @Test
  void anotherSecretDeviceOrStepDoesNotMatch() {
    var claim = OfflineCodes.parse(CODE).orElseThrow();
    byte[] other = SECRET.clone();
    other[31] ^= 1;
    assertFalse(OfflineCodes.matches(other, claim));
    assertFalse(OfflineCodes.matches(SECRET, new OfflineCodes.Claim("0011223344556678", STEP, claim.mac())));
    assertFalse(OfflineCodes.matches(SECRET, new OfflineCodes.Claim(DEVICE, STEP + 1, claim.mac())));
    assertNotEquals(CODE, OfflineCodes.code(SECRET, DEVICE, STEP + 1));
  }

  @Test
  void onlyTheExactTextIsRead() {
    for (String bad : new String[] {null, "", "JX3.", CODE + "A", CODE.substring(0, 41), "JX2." + CODE.substring(4),
        "jx3." + CODE.substring(4), CODE.replace('-', '+'), CODE.replace('_', '/'), CODE.substring(0, 41) + "=",
        CODE.substring(0, 41) + "!", " " + CODE.substring(1)})
      assertTrue(OfflineCodes.parse(bad).isEmpty(), String.valueOf(bad));
    // The last character carries four unused bits: only the canonical spelling is a code.
    assertEquals('g', CODE.charAt(41));
    assertTrue(OfflineCodes.parse(CODE.substring(0, 41) + "h").isEmpty());
  }

  @Test
  void theStepIsAnUnsignedThirtyTwoBitNumber() {
    long last = 0xFFFF_FFFFL;
    assertEquals(last, OfflineCodes.parse(OfflineCodes.code(SECRET, DEVICE, last)).orElseThrow().step());
    assertThrows(IllegalArgumentException.class, () -> OfflineCodes.code(SECRET, DEVICE, last + 1));
    assertThrows(IllegalArgumentException.class, () -> OfflineCodes.code(SECRET, DEVICE, -1));
    assertThrows(IllegalArgumentException.class, () -> OfflineCodes.code(new byte[16], DEVICE, STEP));
    assertThrows(IllegalArgumentException.class, () -> OfflineCodes.code(SECRET, "0011", STEP));
  }

  @Test
  void neitherTheClaimNorTheDeviceRowPrintsWhatProvesIt() {
    var claim = OfflineCodes.parse(CODE).orElseThrow();
    assertFalse(claim.toString().contains(CODE.substring(20)));
    var device = new OfflineCodes.OfflineDevice(java.util.UUID.randomUUID(), java.util.UUID.randomUUID(),
        java.util.UUID.randomUUID(), DEVICE, "digest", java.util.UUID.randomUUID(), "SEALED-SECRET", Instant.EPOCH,
        Instant.EPOCH, Instant.EPOCH, null);
    assertFalse(device.toString().contains("SEALED-SECRET"));
  }
}
