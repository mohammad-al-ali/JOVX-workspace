package com.jovx.api.common.storage;

import static org.junit.jupiter.api.Assertions.*;

import java.awt.Color;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.concurrent.Executors;
import java.util.concurrent.Semaphore;
import java.util.concurrent.TimeUnit;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.Test;

class ImageProcessorTest {
  private final ImageProcessor processor = new ImageProcessor();

  @Test
  void imagesAreDetectedByContentAndShrunk() throws Exception {
    var processed = processor.process(blankPng(3000, 1500));
    assertEquals("image/jpeg", processed.contentType());
    var image = read(processed);
    assertEquals(1200, image.getWidth());
    assertEquals(600, image.getHeight());
    var notImage = assertThrows(ImageProcessor.Rejected.class, () -> processor.process("GIF89a....".getBytes()));
    assertEquals(ImageProcessor.Failure.UNSUPPORTED, notImage.failure());
    var tooLarge = assertThrows(ImageProcessor.Rejected.class, () -> processor.process(new byte[ImageProcessor.MAX_BYTES + 1]));
    assertEquals(ImageProcessor.Failure.TOO_LARGE, tooLarge.failure());
  }

  @Test
  void theOutputSizeFollowsTheOriginalNotTheSubsampledRaster() throws Exception {
    for (int[] size : new int[][] {{4001, 3001, 1200, 900}, {2399, 100, 1200, 50}, {2400, 2400, 1200, 1200},
        {12000, 10, 1200, 1}, {800, 600, 800, 600}, {1, 1, 1, 1}}) {
      var image = read(processor.process(ImageFixtures.rgbaPng(size[0], size[1], 8)));
      assertEquals(size[2], image.getWidth(), size[0] + "x" + size[1]);
      assertEquals(size[3], image.getHeight(), size[0] + "x" + size[1]);
    }
  }

  @Test
  void subsamplingKeepsThePictureInPlace() throws Exception {
    var source = new BufferedImage(4800, 2400, BufferedImage.TYPE_INT_RGB);
    var g = source.createGraphics();
    g.setColor(Color.RED);
    g.fillRect(0, 0, 2400, 2400);
    g.setColor(Color.BLUE);
    g.fillRect(2400, 0, 2400, 2400);
    g.dispose();
    var out = new ByteArrayOutputStream();
    ImageIO.write(source, "png", out);
    var image = read(processor.process(out.toByteArray()));
    assertColor(Color.RED, image, 100, 300);
    assertColor(Color.BLUE, image, 1100, 300);
  }

  @Test
  void oversizedDimensionsAreRefusedFromTheHeader() throws Exception {
    for (int[] size : new int[][] {{12_001, 1}, {1, 12_001}, {6325, 6325}, {10_000, 4001}}) {
      var png = ImageFixtures.rgbaPng(size[0], size[1], 8);
      var refused = assertThrows(ImageProcessor.Rejected.class, () -> processor.process(png), size[0] + "x" + size[1]);
      assertEquals(ImageProcessor.Failure.UNREADABLE, refused.failure());
    }
  }

  @Test
  void webpPicturesAreHeldToASmallerPixelCap() throws Exception {
    var image = read(processor.process(ImageFixtures.losslessWebp(1300, 650)));
    assertEquals(1200, image.getWidth());
    assertEquals(600, image.getHeight());
    for (byte[] webp : java.util.List.of(
        ImageFixtures.losslessWebp(2001, 2000),
        ImageFixtures.losslessWebp(6324, 6324),
        // A small canvas must not smuggle in a large picture, directly or inside an animation frame.
        ImageFixtures.extendedWebp(10, 10, ImageFixtures.losslessWebp(6000, 6000), false),
        ImageFixtures.extendedWebp(10, 10, ImageFixtures.losslessWebp(6000, 6000), true),
        ImageFixtures.extendedWebp(6000, 6000, ImageFixtures.losslessWebp(10, 10), false))) {
      var refused = assertThrows(ImageProcessor.Rejected.class, () -> processor.process(webp));
      assertEquals(ImageProcessor.Failure.UNREADABLE, refused.failure());
    }
    assertEquals(36_000_000, WebpDimensions.largestPixelCount(
        ImageFixtures.extendedWebp(10, 10, ImageFixtures.losslessWebp(6000, 6000), true)));
  }

  @Test
  void aTruncatedWebpIsRefusedCleanly() {
    byte[] valid = ImageFixtures.losslessWebp(100, 100);
    for (int length = 13; length < 30; length++) {
      byte[] cut = java.util.Arrays.copyOf(valid, length);
      assertTrue(WebpDimensions.largestPixelCount(cut) >= 0);
      assertThrows(ImageProcessor.Rejected.class, () -> processor.process(cut));
    }
  }

  @Test
  void aSixteenBitPictureIsProcessed() throws Exception {
    var image = read(processor.process(ImageFixtures.rgbaPng(3000, 2000, 16)));
    assertEquals(1200, image.getWidth());
    assertEquals(800, image.getHeight());
  }

  @Test
  void aBusyProcessorRefusesAfterABoundedWaitAndRecovers() throws Exception {
    var working = new Semaphore(1);
    var busy = new ImageProcessor(working, 4, Duration.ofMillis(50));
    byte[] png = blankPng(10, 10);
    working.acquire();
    var refused = assertThrows(ImageProcessor.Rejected.class, () -> busy.process(png));
    assertEquals(ImageProcessor.Failure.BUSY, refused.failure());
    working.release();
    for (int i = 0; i < 10; i++) busy.process(png); // no permit was lost
    assertEquals(1, working.availablePermits());
  }

  @Test
  void aFullWaitingLineRefusesAtOnce() throws Exception {
    var working = new Semaphore(1);
    var full = new ImageProcessor(working, 0, Duration.ofSeconds(60));
    byte[] png = blankPng(10, 10);
    working.acquire();
    var pool = Executors.newSingleThreadExecutor();
    try {
      var first = pool.submit(() -> full.process(png)); // takes the only place and waits
      while (!working.hasQueuedThreads()) Thread.onSpinWait();
      long started = System.nanoTime();
      var refused = assertThrows(ImageProcessor.Rejected.class, () -> full.process(png));
      assertEquals(ImageProcessor.Failure.BUSY, refused.failure());
      assertTrue(System.nanoTime() - started < TimeUnit.SECONDS.toNanos(30), "no waiting");
      working.release();
      assertTrue(first.get(30, TimeUnit.SECONDS).bytes().length > 0);
      full.process(png);
    } finally {
      pool.shutdownNow();
    }
  }

  @Test
  void aBadImageReleasesItsPlace() throws Exception {
    var working = new Semaphore(1);
    var single = new ImageProcessor(working, 0, Duration.ofMillis(50));
    byte[] broken = {(byte) 0xff, (byte) 0xd8, (byte) 0xff, 0, 1};
    for (int i = 0; i < 3; i++)
      assertEquals(ImageProcessor.Failure.UNREADABLE,
          assertThrows(ImageProcessor.Rejected.class, () -> single.process(broken)).failure());
    single.process(blankPng(10, 10));
  }

  /** The stored picture is 80 x 40 with four coloured quarters: red, green / blue, white. */
  @Test
  void everyExifOrientationIsAppliedAndTheTagDropped() throws Exception {
    Color r = Color.RED, g = Color.GREEN, b = Color.BLUE, w = Color.WHITE;
    // Upright quarters in reading order: top left, top right, bottom left, bottom right.
    Color[][] expected = {
        {r, g, b, w}, {g, r, w, b}, {w, b, g, r}, {b, w, r, g},
        {r, b, g, w}, {b, r, w, g}, {w, g, b, r}, {g, w, r, b}};
    byte[] stored = quartersJpeg();
    for (int orientation = 1; orientation <= 8; orientation++) {
      for (boolean little : new boolean[] {true, false}) {
        var processed = processor.process(withOrientation(stored, orientation, little));
        var image = read(processed);
        boolean sideways = orientation >= 5;
        assertEquals(sideways ? 40 : 80, image.getWidth(), "orientation " + orientation);
        assertEquals(sideways ? 80 : 40, image.getHeight(), "orientation " + orientation);
        for (int quarter = 0; quarter < 4; quarter++)
          assertColor(expected[orientation - 1][quarter], image,
              image.getWidth() * (quarter % 2 == 0 ? 1 : 3) / 4, image.getHeight() * (quarter < 2 ? 1 : 3) / 4);
        assertEquals(1, ExifOrientation.of(processed.bytes()));
        assertFalse(new String(processed.bytes(), StandardCharsets.ISO_8859_1).contains("Exif"));
      }
    }
  }

  @Test
  void aLargeSidewaysPhotoIsTurnedAfterSubsampling() throws Exception {
    var source = new BufferedImage(4000, 3000, BufferedImage.TYPE_INT_RGB);
    var out = new ByteArrayOutputStream();
    ImageIO.write(source, "jpeg", out);
    var image = read(processor.process(withOrientation(out.toByteArray(), 6, false)));
    assertEquals(900, image.getWidth());
    assertEquals(1200, image.getHeight());
    assertColor(Color.BLACK, image, 2, 2);
    assertColor(Color.BLACK, image, 897, 1197);
  }

  @Test
  void damagedExifCountsAsUpright() throws Exception {
    byte[] valid = withOrientation(quartersJpeg(), 6, true);
    assertEquals(6, ExifOrientation.of(valid));
    assertEquals(1, ExifOrientation.of(withOrientation(quartersJpeg(), 9, true)));
    for (int length = 0; length <= 40; length++) // every truncation stays inside the array
      assertTrue(ExifOrientation.of(java.util.Arrays.copyOf(valid, length)) >= 1);
    for (int at = 4; at < 38; at++) {
      byte[] damaged = valid.clone();
      damaged[at] = (byte) 0xff;
      int found = ExifOrientation.of(damaged);
      assertTrue(found >= 1 && found <= 8, "byte " + at);
      try {
        processor.process(damaged);
      } catch (ImageProcessor.Rejected rejected) { // some damage breaks the JPEG itself
        assertEquals(ImageProcessor.Failure.UNREADABLE, rejected.failure(), "byte " + at);
      }
    }
  }

  private static byte[] blankPng(int width, int height) throws IOException {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new BufferedImage(width, height, BufferedImage.TYPE_INT_ARGB), "png", out);
    return out.toByteArray();
  }

  private static byte[] quartersJpeg() throws IOException {
    var image = new BufferedImage(80, 40, BufferedImage.TYPE_INT_RGB);
    var g = image.createGraphics();
    Color[] colors = {Color.RED, Color.GREEN, Color.BLUE, Color.WHITE};
    for (int i = 0; i < 4; i++) {
      g.setColor(colors[i]);
      g.fillRect(i % 2 * 40, i / 2 * 20, 40, 20);
    }
    g.dispose();
    var out = new ByteArrayOutputStream();
    ImageIO.write(image, "jpeg", out);
    return out.toByteArray();
  }

  /** Inserts an Exif APP1 segment holding only the orientation, right after the start marker. */
  private static byte[] withOrientation(byte[] jpeg, int orientation, boolean little) {
    var tiff = ByteBuffer.allocate(26).order(little ? ByteOrder.LITTLE_ENDIAN : ByteOrder.BIG_ENDIAN);
    tiff.put((byte) (little ? 'I' : 'M')).put((byte) (little ? 'I' : 'M')).putShort((short) 42).putInt(8);
    tiff.putShort((short) 1).putShort((short) 0x0112).putShort((short) 3).putInt(1)
        .putShort((short) orientation).putShort((short) 0).putInt(0);
    var out = ByteBuffer.allocate(jpeg.length + 36);
    out.put(jpeg, 0, 2).put((byte) 0xff).put((byte) 0xe1).putShort((short) 34)
        .put("Exif\0\0".getBytes(StandardCharsets.US_ASCII)).put(tiff.array()).put(jpeg, 2, jpeg.length - 2);
    return out.array();
  }

  private static BufferedImage read(ImageProcessor.Processed processed) throws IOException {
    return ImageIO.read(new ByteArrayInputStream(processed.bytes()));
  }

  private static void assertColor(Color expected, BufferedImage image, int x, int y) {
    var actual = new Color(image.getRGB(x, y));
    assertTrue(Math.abs(actual.getRed() - expected.getRed()) < 60 && Math.abs(actual.getGreen() - expected.getGreen()) < 60
        && Math.abs(actual.getBlue() - expected.getBlue()) < 60, "at " + x + "," + y + ": " + actual);
  }
}
