package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;

import java.util.Base64;
import org.junit.jupiter.api.Test;

class OfflineCodeCipherTest {
  static final String KEY = Base64.getEncoder().encodeToString(new byte[32]);
  private static final String DEVICE = "0011223344556677";
  private final OfflineCodeCipher cipher = new OfflineCodeCipher(KEY);
  private final byte[] secret = new byte[32];

  {
    for (int i = 0; i < secret.length; i++) secret[i] = (byte) (i + 1);
  }

  @Test
  void aSealedSecretOpensOnlyForItsDeviceAndKey() {
    String sealed = cipher.seal(secret, DEVICE);
    assertArrayEquals(secret, cipher.open(sealed, DEVICE).orElseThrow());
    assertFalse(sealed.contains(Base64.getEncoder().withoutPadding().encodeToString(secret)));
    assertNotEquals(sealed, cipher.seal(secret, DEVICE), "a fresh nonce every time");
    assertTrue(sealed.length() <= 120, "fits the column");

    assertTrue(cipher.open(sealed, "0011223344556678").isEmpty(), "moved to another device row");
    byte[] otherKey = new byte[32];
    otherKey[0] = 1;
    assertTrue(new OfflineCodeCipher(Base64.getEncoder().encodeToString(otherKey)).open(sealed, DEVICE).isEmpty());
    char flipped = sealed.charAt(30) == 'A' ? 'B' : 'A';
    assertTrue(cipher.open(sealed.substring(0, 30) + flipped + sealed.substring(31), DEVICE).isEmpty(), "tampered");
    for (String bad : new String[] {null, "", "AAAA", "not base64 !"})
      assertTrue(cipher.open(bad, DEVICE).isEmpty(), String.valueOf(bad));
  }

  @Test
  void withoutAKeyTheFeatureIsOff() {
    for (String blank : new String[] {null, "", "  "}) {
      var off = new OfflineCodeCipher(blank);
      assertFalse(off.configured());
      assertTrue(off.open("AAAA", DEVICE).isEmpty());
      assertThrows(IllegalStateException.class, () -> off.seal(secret, DEVICE));
    }
    assertTrue(cipher.configured());
  }

  @Test
  void aWrongKeyStopsTheStartWithoutPrintingIt() {
    String shortKey = Base64.getEncoder().encodeToString(new byte[] {7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7});
    for (String wrong : new String[] {shortKey, "SECRET-KEY-TEXT!"}) {
      var failure = assertThrows(IllegalStateException.class, () -> new OfflineCodeCipher(wrong));
      assertFalse(failure.getMessage().contains(wrong));
      assertNull(failure.getCause());
    }
  }
}
