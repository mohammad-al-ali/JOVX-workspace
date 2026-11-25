package com.jovx.api.common.storage;

import java.awt.geom.AffineTransform;

/**
 * The EXIF orientation (1 to 8) of a JPEG. Cameras store the sensor's pixels and say here how to turn
 * them, so it has to be applied before the metadata is dropped. Anything unreadable counts as upright.
 */
final class ExifOrientation {
  static final int UPRIGHT = 1;
  private static final int TAG = 0x0112;
  private static final int TYPE_SHORT = 3;

  private ExifOrientation() {}

  /** Walks the JPEG segments before the image data, looking for the Exif APP1 block. */
  static int of(byte[] jpeg) {
    int at = 2;
    while (at + 4 <= jpeg.length && (jpeg[at] & 0xff) == 0xff) {
      int marker = jpeg[at + 1] & 0xff;
      if (marker == 0xff) { // fill byte
        at++;
        continue;
      }
      if (marker == 0xda || marker == 0xd9) break; // image data or end
      int length = (jpeg[at + 2] & 0xff) << 8 | (jpeg[at + 3] & 0xff);
      int end = at + 2 + length;
      if (length < 2 || end > jpeg.length) break;
      if (marker == 0xe1 && length >= 8 && isExif(jpeg, at + 4)) return fromTiff(jpeg, at + 10, end);
      at = end;
    }
    return UPRIGHT;
  }

  private static boolean isExif(byte[] b, int at) {
    return b[at] == 'E' && b[at + 1] == 'x' && b[at + 2] == 'i' && b[at + 3] == 'f' && b[at + 4] == 0 && b[at + 5] == 0;
  }

  /** Reads the first image file directory of the TIFF structure inside [start, end). */
  private static int fromTiff(byte[] b, int start, int end) {
    if (end - start < 8) return UPRIGHT;
    boolean little = b[start] == 'I' && b[start + 1] == 'I';
    if (!little && !(b[start] == 'M' && b[start + 1] == 'M')) return UPRIGHT;
    if (number(b, start + 2, 2, little) != 42) return UPRIGHT;
    long offset = number(b, start + 4, 4, little);
    if (offset < 8 || offset > end - start - 2) return UPRIGHT;
    int directory = start + (int) offset;
    long entries = number(b, directory, 2, little);
    for (int i = 0; i < entries; i++) {
      int entry = directory + 2 + i * 12;
      if (entry + 12 > end) break;
      if (number(b, entry, 2, little) != TAG) continue;
      long value = number(b, entry + 8, 2, little);
      return number(b, entry + 2, 2, little) == TYPE_SHORT && value >= 1 && value <= 8 ? (int) value : UPRIGHT;
    }
    return UPRIGHT;
  }

  private static long number(byte[] b, int at, int bytes, boolean little) {
    long value = 0;
    for (int i = 0; i < bytes; i++) value = value << 8 | (b[at + (little ? bytes - 1 - i : i)] & 0xff);
    return value;
  }

  /** Orientations 5 to 8 turn the picture by a quarter, so width and height trade places. */
  static boolean swapsEdges(int orientation) {
    return orientation >= 5;
  }

  /** Maps a stored picture of the given size onto the upright one. */
  static AffineTransform transform(int orientation, int width, int height) {
    return switch (orientation) {
      case 2 -> new AffineTransform(-1, 0, 0, 1, width, 0); // mirrored left to right
      case 3 -> new AffineTransform(-1, 0, 0, -1, width, height); // half turn
      case 4 -> new AffineTransform(1, 0, 0, -1, 0, height); // mirrored top to bottom
      case 5 -> new AffineTransform(0, 1, 1, 0, 0, 0); // mirrored across the main diagonal
      case 6 -> new AffineTransform(0, 1, -1, 0, height, 0); // quarter turn clockwise
      case 7 -> new AffineTransform(0, -1, -1, 0, height, width); // mirrored across the other diagonal
      case 8 -> new AffineTransform(0, -1, 1, 0, 0, width); // quarter turn anticlockwise
      default -> new AffineTransform();
    };
  }
}
