package com.jovx.api.membership.model;

import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.time.Duration;
import java.time.Instant;
import java.util.Arrays;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;
import java.util.regex.Pattern;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

/**
 * The card code a member's phone makes by itself, without a connection (owner decisions 2026-11-30).
 *
 * <p>Text: {@code "JX3."} followed by the unpadded base64url of 28 bytes: the device id (8 bytes), the time
 * step (4 bytes, big-endian: Unix seconds divided by the step length) and the first 16 bytes of
 * HMAC-SHA256(device secret, ASCII "JX3." + device id + time step). Always 42 characters.
 */
public final class OfflineCodes {
  public static final String PREFIX = "JX3.";
  public static final int SECRET_BYTES = 32;
  public static final int DEVICE_ID_BYTES = 8;
  public static final int MAC_BYTES = 16;
  public static final int LENGTH = 42;
  private static final int PAYLOAD_BYTES = DEVICE_ID_BYTES + 4 + MAC_BYTES;
  private static final long MAX_STEP = 0xFFFF_FFFFL;
  private static final Pattern DEVICE_ID = Pattern.compile("[0-9a-f]{16}");
  private static final byte[] LABEL = PREFIX.getBytes(StandardCharsets.US_ASCII);

  private OfflineCodes() {}

  /** What a code claims; nothing in it is trusted before {@link #matches}. */
  public record Claim(String deviceId, long step, byte[] mac) {
    @Override
    public String toString() {
      return "Claim[" + deviceId + "," + step + "]";
    }
  }

  /**
   * One enrolled phone of an account (V30). secretCipher is the device secret, encrypted; holder is the
   * card holder, equal to account unless account is a family account. lastStep is the newest time step a
   * scan has accepted, or null.
   */
  public record OfflineDevice(
      UUID account, UUID holder, UUID cardId, String deviceId, String installationDigest, UUID sessionId,
      String secretCipher, Instant enrolledAt, Instant lastContactAt, Instant expiresAt, Long lastStep) {
    @Override
    public String toString() {
      return "OfflineDevice[" + deviceId + "]";
    }
  }

  public static boolean deviceId(String text) {
    return text != null && DEVICE_ID.matcher(text).matches();
  }

  public static long step(Instant at, Duration length) {
    return Math.floorDiv(at.getEpochSecond(), length.toSeconds());
  }

  /** Empty for anything that is not exactly the text {@link #code} writes. */
  public static Optional<Claim> parse(String code) {
    if (code == null || code.length() != LENGTH || !code.startsWith(PREFIX)) return Optional.empty();
    byte[] payload;
    try {
      payload = Base64.getUrlDecoder().decode(code.substring(PREFIX.length()));
    } catch (IllegalArgumentException ex) {
      return Optional.empty();
    }
    if (payload.length != PAYLOAD_BYTES || !code.equals(text(payload))) return Optional.empty();
    ByteBuffer in = ByteBuffer.wrap(payload);
    byte[] id = new byte[DEVICE_ID_BYTES];
    in.get(id);
    long step = Integer.toUnsignedLong(in.getInt());
    byte[] mac = new byte[MAC_BYTES];
    in.get(mac);
    return Optional.of(new Claim(HexFormat.of().formatHex(id), step, mac));
  }

  /** The code of this device for this time step. */
  public static String code(byte[] secret, String deviceId, long step) {
    return text(ByteBuffer.allocate(PAYLOAD_BYTES).put(HexFormat.of().parseHex(deviceId)).putInt((int) checked(step))
        .put(mac(secret, deviceId, step)).array());
  }

  /** Compared in constant time. */
  public static boolean matches(byte[] secret, Claim claim) {
    return MessageDigest.isEqual(mac(secret, claim.deviceId(), claim.step()), claim.mac());
  }

  static byte[] mac(byte[] secret, String deviceId, long step) {
    if (secret == null || secret.length != SECRET_BYTES || !deviceId(deviceId))
      throw new IllegalArgumentException("device");
    try {
      Mac hmac = Mac.getInstance("HmacSHA256");
      hmac.init(new SecretKeySpec(secret, "HmacSHA256"));
      hmac.update(LABEL);
      hmac.update(HexFormat.of().parseHex(deviceId));
      hmac.update(ByteBuffer.allocate(4).putInt((int) checked(step)).array());
      return Arrays.copyOf(hmac.doFinal(), MAC_BYTES);
    } catch (GeneralSecurityException ex) {
      throw new IllegalStateException(ex);
    }
  }

  private static long checked(long step) {
    if (step < 0 || step > MAX_STEP) throw new IllegalArgumentException("step");
    return step;
  }

  private static String text(byte[] payload) {
    return PREFIX + Base64.getUrlEncoder().withoutPadding().encodeToString(payload);
  }
}
