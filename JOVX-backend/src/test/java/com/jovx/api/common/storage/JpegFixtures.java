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

  private static byte[] encode(BufferedImage image, boolean progressive) throws IOException {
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

  /** How many repeats keep the file within the size limit. */
  static int copiesThatFit(byte[] jpeg) {
    int scan = withRepeatedLastScan(jpeg, 1).length - jpeg.length;
    return (ImageProcessor.MAX_BYTES - jpeg.length) / scan;
  }
}
