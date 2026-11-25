package com.jovx.api.common.storage;

import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.Arrays;
import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.ImageWriteParam;

/** JPEG files built in the test. */
final class JpegFixtures {
  private JpegFixtures() {}

  static byte[] jpeg(int width, int height, boolean progressive) throws IOException {
    return encode(new BufferedImage(width, height, BufferedImage.TYPE_INT_RGB), progressive);
  }

  static byte[] grayJpeg(int width, int height, boolean progressive) throws IOException {
    return encode(new BufferedImage(width, height, BufferedImage.TYPE_BYTE_GRAY), progressive);
  }

  static byte[] encode(BufferedImage image, boolean progressive) throws IOException {
    var writer = ImageIO.getImageWritersByFormatName("jpeg").next();
    var out = new ByteArrayOutputStream();
    try (var stream = ImageIO.createImageOutputStream(out)) {
      writer.setOutput(stream);
      var param = writer.getDefaultWriteParam();
      if (progressive) param.setProgressiveMode(ImageWriteParam.MODE_DEFAULT);
      writer.write(null, new IIOImage(image, null, null), param);
    } finally {
      writer.dispose();
    }
    return out.toByteArray();
  }

  /** Appends copies of the last scan before the end marker: each costs the decoder a pass over the picture. */
  static byte[] withRepeatedLastScan(byte[] jpeg, int copies) {
    int end = jpeg.length - 2;
    int last = end;
    while (last > 0 && !((jpeg[last] & 0xff) == 0xff && (jpeg[last + 1] & 0xff) == 0xda)) last--;
    byte[] scan = Arrays.copyOfRange(jpeg, last, end);
    var out = new ByteArrayOutputStream();
    out.write(jpeg, 0, end);
    for (int i = 0; i < copies; i++) out.write(scan, 0, scan.length);
    out.write(jpeg, end, 2);
    return out.toByteArray();
  }

  /**
   * Hides {@code segments} x {@code scansPerSegment} extra scans from a reader that trusts segment lengths.
   * A restart interval of one makes the decoder look for a restart marker after the first block; finding the
   * reserved marker 0x02 instead, it resynchronises by searching for the next marker, so it walks into the
   * segment and reads the scan headers inside. The first segment follows the first scan; the others chain.
   */
  static byte[] withHiddenScans(byte[] jpeg, int segments, int scansPerSegment) {
    int firstScan = indexOfScan(jpeg, 0);
    int afterFirstScan = nextMarker(jpeg, firstScan + 2 + length(jpeg, firstScan));
    byte[] header = Arrays.copyOfRange(jpeg, firstScan, firstScan + 2 + length(jpeg, firstScan)); // its tables are defined
    var hidden = new ByteArrayOutputStream();
    for (int i = 0; i < scansPerSegment; i++) {
      hidden.write(header, 0, header.length);
      hidden.write(0);
    }
    var out = new ByteArrayOutputStream();
    out.write(jpeg, 0, firstScan);
    out.writeBytes(new byte[] {(byte) 0xff, (byte) 0xdd, 0, 4, 0, 1}); // restart interval of one
    out.write(jpeg, firstScan, afterFirstScan - firstScan);
    for (int i = 0; i < segments; i++) {
      int size = hidden.size() + 2;
      if (size > 0xffff) throw new IllegalArgumentException("Too many scans for one segment");
      out.writeBytes(new byte[] {(byte) 0xff, 0x02, (byte) (size >> 8), (byte) size});
      out.writeBytes(hidden.toByteArray());
    }
    out.write(jpeg, afterFirstScan, jpeg.length - afterFirstScan);
    return out.toByteArray();
  }

  private static int indexOfScan(byte[] jpeg, int from) {
    for (int at = from; at + 1 < jpeg.length; at++)
      if ((jpeg[at] & 0xff) == 0xff && (jpeg[at + 1] & 0xff) == 0xda) return at;
    return -1;
  }

  /** The next 0xFF that starts a marker rather than a stuffed data byte. */
  private static int nextMarker(byte[] jpeg, int from) {
    int at = from;
    while (!((jpeg[at] & 0xff) == 0xff && (jpeg[at + 1] & 0xff) != 0 && (jpeg[at + 1] & 0xff) != 0xff)) at++;
    return at;
  }

  private static int length(byte[] jpeg, int marker) {
    return (jpeg[marker + 2] & 0xff) << 8 | (jpeg[marker + 3] & 0xff);
  }

  /** How many repeats keep the file within the size limit. */
  static int copiesThatFit(byte[] jpeg) {
    int scan = withRepeatedLastScan(jpeg, 1).length - jpeg.length;
    return (ImageProcessor.MAX_BYTES - jpeg.length) / scan;
  }
}
