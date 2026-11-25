package com.jovx.api.common.storage;

import java.io.ByteArrayOutputStream;
import java.io.DataOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.util.zip.CRC32;
import java.util.zip.Deflater;
import java.util.zip.DeflaterOutputStream;

/** Image files written byte by byte, so a huge picture costs the test no bitmap. */
final class ImageFixtures {
  private ImageFixtures() {}

  /** A black, fully opaque-or-not RGBA PNG of any size; rows are streamed into the compressor. */
  static byte[] rgbaPng(int width, int height, int bitDepth) throws IOException {
    var data = new ByteArrayOutputStream();
    var deflater = new Deflater(Deflater.BEST_COMPRESSION);
    try (var out = new DeflaterOutputStream(data, deflater)) {
      byte[] row = new byte[1 + width * 4 * bitDepth / 8]; // filter byte 0, then zero samples
      for (int y = 0; y < height; y++) out.write(row);
    } finally {
      deflater.end();
    }
    var header = ByteBuffer.allocate(13).putInt(width).putInt(height).put((byte) bitDepth).put((byte) 6)
        .put((byte) 0).put((byte) 0).put((byte) 0).array();
    var png = new ByteArrayOutputStream();
    png.write(new byte[] {(byte) 0x89, 'P', 'N', 'G', '\r', '\n', 0x1a, '\n'});
    chunk(png, "IHDR", header);
    chunk(png, "IDAT", data.toByteArray());
    chunk(png, "IEND", new byte[0]);
    return png.toByteArray();
  }

  private static void chunk(ByteArrayOutputStream png, String type, byte[] body) throws IOException {
    var out = new DataOutputStream(png);
    byte[] name = type.getBytes(StandardCharsets.US_ASCII);
    var crc = new CRC32();
    crc.update(name);
    crc.update(body);
    out.writeInt(body.length);
    out.write(name);
    out.write(body);
    out.writeInt((int) crc.getValue());
  }

  /**
   * A lossless WebP of one colour: no transforms and five prefix codes of a single symbol each, so the
   * pixels take no bits at all and any size fits in a few dozen bytes.
   */
  static byte[] losslessWebp(int width, int height) {
    var bits = new Bits();
    bits.put(width - 1, 14);
    bits.put(height - 1, 14);
    bits.put(0, 1); // alpha is not used
    bits.put(0, 3); // version
    bits.put(0, 1); // no transform
    bits.put(0, 1); // no colour cache
    bits.put(0, 1); // one prefix code group
    for (int symbol : new int[] {128, 64, 32, 255, 0}) { // green, red, blue, alpha, distance
      bits.put(1, 1); // simple code
      bits.put(0, 1); // one symbol
      bits.put(1, 1); // written with 8 bits
      bits.put(symbol, 8);
    }
    bits.put(0, 32); // padding the reader may look ahead into
    byte[] stream = bits.bytes();
    int chunk = 1 + stream.length, padded = chunk + (chunk & 1);
    var out = ByteBuffer.allocate(20 + padded).order(ByteOrder.LITTLE_ENDIAN);
    out.put("RIFF".getBytes(StandardCharsets.US_ASCII)).putInt(12 + padded)
        .put("WEBPVP8L".getBytes(StandardCharsets.US_ASCII)).putInt(chunk).put((byte) 0x2f).put(stream);
    return out.array();
  }

  /**
   * The extended WebP form: a VP8X canvas of its own size followed by the picture chunk of a simple file,
   * optionally wrapped in an animation frame.
   */
  static byte[] extendedWebp(int canvasWidth, int canvasHeight, byte[] simple, boolean animated) {
    byte[] picture = java.util.Arrays.copyOfRange(simple, 12, simple.length);
    var canvas = ByteBuffer.allocate(18).order(ByteOrder.LITTLE_ENDIAN);
    canvas.put("VP8X".getBytes(StandardCharsets.US_ASCII)).putInt(10).putInt(animated ? 2 : 0);
    int24(canvas, canvasWidth - 1);
    int24(canvas, canvasHeight - 1);
    if (animated) {
      var frame = ByteBuffer.allocate(24 + picture.length).order(ByteOrder.LITTLE_ENDIAN);
      frame.put("ANMF".getBytes(StandardCharsets.US_ASCII)).putInt(16 + picture.length).put(new byte[16]).put(picture);
      picture = frame.array();
    }
    var out = ByteBuffer.allocate(30 + picture.length).order(ByteOrder.LITTLE_ENDIAN);
    out.put("RIFF".getBytes(StandardCharsets.US_ASCII)).putInt(22 + picture.length)
        .put("WEBP".getBytes(StandardCharsets.US_ASCII)).put(canvas.array()).put(picture);
    return out.array();
  }

  private static void int24(ByteBuffer out, int value) {
    out.put((byte) value).put((byte) (value >> 8)).put((byte) (value >> 16));
  }

  /** Least significant bit first, as VP8L reads. */
  private static final class Bits {
    private final ByteArrayOutputStream out = new ByteArrayOutputStream();
    private int current, used;

    void put(long value, int count) {
      for (int i = 0; i < count; i++) {
        current |= (int) (value >>> i & 1) << used;
        if (++used == 8) {
          out.write(current);
          current = 0;
          used = 0;
        }
      }
    }

    byte[] bytes() {
      if (used > 0) put(0, 8 - used);
      return out.toByteArray();
    }
  }
}
