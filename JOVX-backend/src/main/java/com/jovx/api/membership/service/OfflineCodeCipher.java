package com.jovx.api.membership.service;

import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Arrays;
import java.util.Base64;
import java.util.Optional;
import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/**
 * Keeps device secrets unreadable in the database (owner decision 2026-11-30): AES-256-GCM under a key that
 * comes only from the environment, so a copy of the database alone cannot make a member's code. Each
 * secret is bound to what its row says ({@code binding}: device, account, holder and card); copied into
 * another row, or beside other values, it does not open.
 */
@Component
@Profile("local-postgres")
class OfflineCodeCipher {
  private static final int NONCE_BYTES = 12;
  private static final int TAG_BITS = 128;
  private static final SecureRandom RANDOM = new SecureRandom();
  private final SecretKeySpec key;

  /** A blank key switches the feature off; anything but 32 bytes in base64 stops the start. */
  OfflineCodeCipher(@Value("${jovx.membership.offline-code.secret-key:}") String base64Key) {
    if (base64Key == null || base64Key.isBlank()) {
      key = null;
      return;
    }
    byte[] bytes;
    try {
      bytes = Base64.getDecoder().decode(base64Key.strip());
    } catch (IllegalArgumentException ex) {
      // Without the cause: its message quotes a character of the key.
      throw new IllegalStateException("jovx.membership.offline-code.secret-key is not base64");
    }
    if (bytes.length != 32)
      throw new IllegalStateException("jovx.membership.offline-code.secret-key must be 32 bytes in base64");
    key = new SecretKeySpec(bytes, "AES");
    Arrays.fill(bytes, (byte) 0);
  }

  boolean configured() {
    return key != null;
  }

  String seal(byte[] secret, String binding) {
    byte[] nonce = new byte[NONCE_BYTES];
    RANDOM.nextBytes(nonce);
    try {
      byte[] sealed = cipher(Cipher.ENCRYPT_MODE, nonce, binding).doFinal(secret);
      byte[] out = Arrays.copyOf(nonce, NONCE_BYTES + sealed.length);
      System.arraycopy(sealed, 0, out, NONCE_BYTES, sealed.length);
      return Base64.getEncoder().withoutPadding().encodeToString(out);
    } catch (GeneralSecurityException ex) {
      throw new IllegalStateException("Device secret was not sealed");
    }
  }

  /** Empty when the text was not sealed with this key for this binding. */
  Optional<byte[]> open(String sealed, String binding) {
    if (key == null || sealed == null) return Optional.empty();
    try {
      byte[] in = Base64.getDecoder().decode(sealed);
      if (in.length <= NONCE_BYTES) return Optional.empty();
      return Optional.of(cipher(Cipher.DECRYPT_MODE, Arrays.copyOf(in, NONCE_BYTES), binding)
          .doFinal(in, NONCE_BYTES, in.length - NONCE_BYTES));
    } catch (GeneralSecurityException | IllegalArgumentException ex) {
      return Optional.empty();
    }
  }

  private Cipher cipher(int mode, byte[] nonce, String binding) throws GeneralSecurityException {
    if (key == null) throw new IllegalStateException("Offline codes are not configured");
    Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
    cipher.init(mode, key, new GCMParameterSpec(TAG_BITS, nonce));
    cipher.updateAAD(binding.getBytes(StandardCharsets.US_ASCII));
    return cipher;
  }
}
