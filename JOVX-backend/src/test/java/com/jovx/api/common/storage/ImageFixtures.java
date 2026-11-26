package com.jovx.api.common.storage;

import java.io.ByteArrayOutputStream;
import java.io.DataOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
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
}
