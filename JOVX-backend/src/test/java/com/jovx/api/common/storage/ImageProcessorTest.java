package com.jovx.api.common.storage;

import static org.junit.jupiter.api.Assertions.*;

import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.Test;

class ImageProcessorTest {
  @Test
  void imagesAreDetectedByContentAndShrunk() throws Exception {
    var processor = new ImageProcessor();
    var out = new ByteArrayOutputStream();
    ImageIO.write(new BufferedImage(3000, 1500, BufferedImage.TYPE_INT_ARGB), "png", out);
    var processed = processor.process(out.toByteArray());
    assertEquals("image/jpeg", processed.contentType());
    var image = ImageIO.read(new ByteArrayInputStream(processed.bytes()));
    assertEquals(1200, image.getWidth());
    assertEquals(600, image.getHeight());
    var notImage = assertThrows(ImageProcessor.Rejected.class, () -> processor.process("GIF89a....".getBytes()));
    assertEquals(ImageProcessor.Failure.UNSUPPORTED, notImage.failure());
    var tooLarge = assertThrows(ImageProcessor.Rejected.class, () -> processor.process(new byte[ImageProcessor.MAX_BYTES + 1]));
    assertEquals(ImageProcessor.Failure.TOO_LARGE, tooLarge.failure());
  }
}
