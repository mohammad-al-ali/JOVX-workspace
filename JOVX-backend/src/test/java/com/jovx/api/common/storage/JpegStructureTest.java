package com.jovx.api.common.storage;

import static org.junit.jupiter.api.Assertions.*;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.time.Duration;
import java.util.concurrent.Semaphore;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.Test;

class JpegStructureTest {
  private final ImageProcessor processor = new ImageProcessor();

  private void refusedAsUnreadable(byte[] jpeg) {
    assertTrue(jpeg.length <= ImageProcessor.MAX_BYTES, "the fixture must pass the size limit");
    // No permit is free: the answer must come from the markers, before the decoder is involved.
    var guarded = new ImageProcessor(new Semaphore(0), 0, Duration.ZERO);
    var refused = assertThrows(ImageProcessor.Rejected.class, () -> guarded.process(jpeg));
    assertEquals(ImageProcessor.Failure.UNREADABLE, refused.failure());
  }

  @Test
  void aPhoneSizedProgressivePhotoIsProcessed() throws Exception {
    byte[] jpeg = JpegFixtures.jpeg(3264, 2448, true);
    var structure = JpegStructure.of(jpeg);
    assertTrue(structure.progressive());
    assertTrue(structure.scans() > 1 && structure.scans() <= JpegStructure.MAX_SCANS, structure.toString());
    var image = ImageIO.read(new ByteArrayInputStream(processor.process(jpeg).bytes()));
    assertEquals(1200, image.getWidth());
    assertEquals(900, image.getHeight());
  }

  @Test
  void aHugeProgressivePictureIsRefused() throws Exception {
    byte[] jpeg = JpegFixtures.grayJpeg(12_000, 3328, true);
    assertTrue(JpegStructure.of(jpeg).progressive());
    refusedAsUnreadable(jpeg);
    // The same size in one sequential pass needs no coefficient buffer and stays accepted.
    assertEquals(1200, ImageIO.read(new ByteArrayInputStream(
        processor.process(JpegFixtures.grayJpeg(12_000, 3328, false)).bytes())).getWidth());
  }

  @Test
  void repeatedScansAreRefused() throws Exception {
    byte[] small = JpegFixtures.jpeg(640, 480, true);
    int scans = JpegStructure.of(small).scans();
    byte[] flood = JpegFixtures.withRepeatedLastScan(small, JpegFixtures.copiesThatFit(small));
    assertTrue(JpegStructure.of(flood).scans() > 1000, "the fixture repeats the scan many times");
    refusedAsUnreadable(flood);
    int room = JpegStructure.MAX_SCANS - scans;
    refusedAsUnreadable(JpegFixtures.withRepeatedLastScan(small, room + 1));
    assertTrue(JpegStructure.of(JpegFixtures.withRepeatedLastScan(small, room)).withinLimits());
    // A sequential file with extra scans is buffered and counted in the same way.
    byte[] sequential = JpegFixtures.jpeg(640, 480, false);
    refusedAsUnreadable(JpegFixtures.withRepeatedLastScan(sequential, JpegStructure.MAX_SCANS));
  }

  @Test
  void scansAreCountedThroughStuffedBytesRestartMarkersFillAndStrayBytes() {
    var file = new Bytes().marker(0xd8).frame(0xc2, 100, 100, 3)
        .scan(3).data(1, 0xff, 0x00, 0xda, 0xff, 0xd0, 2, 0xff, 0xd7, 0xff, 0x00)
        .data(0xff, 0xff, 0xff) // fill before the next marker
        .scan(1).data(7, 7).data(0xff, 0x00)
        .data(0x12, 0x34) // stray bytes between segments are skipped, as the decoder does
        .scan(1).marker(0xd9)
        .scan(1); // after the end of the image nothing is read
    assertEquals(new JpegStructure(10_000, 3, true, 3, 3), JpegStructure.of(file.bytes()));
  }

  @Test
  void markersInsideOtherSegmentsAreNotCounted() {
    var file = new Bytes().marker(0xd8).segment(0xe1, 0xff, 0xda, 0xff, 0xd9, 0xff, 0xc2)
        .frame(0xc0, 20, 10, 3).scan(3).data(5).marker(0xd9);
    assertEquals(new JpegStructure(200, 3, false, 1, 3), JpegStructure.of(file.bytes()));
  }

  @Test
  void theLimitsDependOnWhetherTheDecoderBuffersThePicture() {
    assertTrue(new JpegStructure(40_000_000, 3, false, 1, 3).withinLimits(), "one sequential pass");
    assertTrue(new JpegStructure(8_000_000, 3, true, 10, 3).withinLimits());
    assertFalse(new JpegStructure(8_000_001, 3, true, 10, 3).withinLimits(), "progressive");
    assertFalse(new JpegStructure(8_000_001, 1, true, 1, 1).withinLimits(), "progressive with one scan");
    assertFalse(new JpegStructure(8_000_001, 3, false, 3, 1).withinLimits(), "one scan per component");
    assertFalse(new JpegStructure(8_000_001, 3, false, 1, 1).withinLimits(), "first scan is partial");
    assertFalse(new JpegStructure(100, 3, true, 41, 3).withinLimits(), "too many scans");
    assertFalse(new JpegStructure(100, 4, false, 1, 4).withinLimits(), "four colour components");
  }

  @Test
  void brokenOrUnusualFilesAreRefused() {
    for (int coding : new int[] {0xc3, 0xc5, 0xc9, 0xca, 0xcf}) // lossless, hierarchical, arithmetic
      assertNull(JpegStructure.of(new Bytes().marker(0xd8).frame(coding, 10, 10, 3).scan(3).bytes()));
    var twoFrames = new Bytes().marker(0xd8).frame(0xc0, 10, 10, 3).frame(0xc0, 9000, 9000, 3).scan(3);
    assertNull(JpegStructure.of(twoFrames.bytes()));
    assertNull(JpegStructure.of(new Bytes().marker(0xd8).scan(3).bytes()), "no frame");
    assertNull(JpegStructure.of(new Bytes().marker(0xd8).frame(0xc0, 10, 10, 3).bytes()), "no scan");
    assertNull(JpegStructure.of(new Bytes().marker(0xd8).data(0xff, 0xe0, 0, 1).bytes()), "impossible length");
    assertNull(JpegStructure.of(new Bytes().marker(0xd8).data(0xff, 0xe0, 9, 9, 1).bytes()), "past the end");
    byte[] valid = new Bytes().marker(0xd8).frame(0xc0, 10, 10, 3).scan(3).marker(0xd9).bytes();
    for (int length = 0; length < valid.length; length++) {
      var cut = JpegStructure.of(java.util.Arrays.copyOf(valid, length)); // never reads outside the array
      assertTrue(cut == null || cut.scans() == 1);
    }
  }

  private static final class Bytes {
    private final ByteArrayOutputStream out = new ByteArrayOutputStream();

    Bytes data(int... values) {
      for (int value : values) out.write(value);
      return this;
    }

    Bytes marker(int marker) {
      return data(0xff, marker);
    }

    Bytes segment(int marker, int... body) {
      return marker(marker).data((body.length + 2) >> 8, (body.length + 2) & 0xff).data(body);
    }

    Bytes frame(int marker, int width, int height, int components) {
      int[] body = new int[6 + components * 3];
      int[] head = {8, height >> 8, height & 0xff, width >> 8, width & 0xff, components};
      System.arraycopy(head, 0, body, 0, head.length);
      return segment(marker, body);
    }

    Bytes scan(int components) {
      int[] body = new int[4 + components * 2];
      body[0] = components;
      return segment(0xda, body);
    }

    byte[] bytes() {
      return out.toByteArray();
    }
  }
}
