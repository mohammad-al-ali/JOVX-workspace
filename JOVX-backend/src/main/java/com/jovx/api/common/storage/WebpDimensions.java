package com.jovx.api.common.storage;

/**
 * Every picture size a WebP file declares. The canvas, the picture chunks and the animation frames each
 * carry their own, and the decoder's reported size does not bound the others.
 */
final class WebpDimensions {
  private WebpDimensions() {}

  /** The largest width times height declared anywhere in the file; 0 when none can be read. */
  static long largestPixelCount(byte[] webp) {
    return scan(webp, 12, webp.length, true);
  }

  private static long scan(byte[] b, int from, int to, boolean intoFrames) {
    long largest = 0;
    long at = from;
    while (at + 8 <= to) {
      int chunk = (int) at, body = chunk + 8;
      long size = number(b, chunk + 4, 4);
      if (is(b, chunk, "VP8X") && body + 10 <= to) {
        largest = Math.max(largest, (number(b, body + 4, 3) + 1) * (number(b, body + 7, 3) + 1));
      } else if (is(b, chunk, "VP8 ") && body + 10 <= to) { // 3 bytes frame tag, 3 start code, 14-bit sizes
        largest = Math.max(largest, (number(b, body + 6, 2) & 0x3fff) * (number(b, body + 8, 2) & 0x3fff));
      } else if (is(b, chunk, "VP8L") && body + 5 <= to) { // signature byte, then two 14-bit sizes minus one
        long bits = number(b, body + 1, 4);
        largest = Math.max(largest, ((bits & 0x3fff) + 1) * ((bits >>> 14 & 0x3fff) + 1));
      } else if (intoFrames && is(b, chunk, "ANMF") && body + 16 <= to) {
        largest = Math.max(largest, scan(b, body + 16, (int) Math.min(to, body + size), false));
      }
      at = body + size + (size & 1); // chunks are padded to an even length
    }
    return largest;
  }

  private static boolean is(byte[] b, int at, String name) {
    for (int i = 0; i < 4; i++) if (b[at + i] != name.charAt(i)) return false;
    return true;
  }

  /** Little endian. */
  private static long number(byte[] b, int at, int bytes) {
    long value = 0;
    for (int i = bytes - 1; i >= 0; i--) value = value << 8 | (b[at + i] & 0xff);
    return value;
  }
}
