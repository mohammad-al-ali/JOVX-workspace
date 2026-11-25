package com.jovx.api.common.storage;

import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.time.Duration;
import java.util.concurrent.Semaphore;
import java.util.concurrent.TimeUnit;
import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.ImageWriteParam;
import javax.imageio.stream.MemoryCacheImageInputStream;

/**
 * Decision 64, narrowed by the owner on 2026-11-25: JPEG or PNG up to 2 MB (no WebP); the type is detected
 * from the bytes, never trusted from the request. Output is always a re-encoded JPEG of at most 1200 px, turned upright according
 * to the JPEG's EXIF orientation, which also strips metadata.
 *
 * <p>Memory and time are bounded for a small instance: source dimensions are capped, JPEGs that need
 * several passes are held to the limits of {@code JpegStructure}, the decoder itself stops after that many
 * passes, large images are subsampled while decoding, and one shared instance works on one image at a time
 * with a short waiting line.
 */
public final class ImageProcessor {
  public static final int MAX_BYTES = 2 * 1024 * 1024;
  static final int MAX_EDGE = 1200;
  static final int MAX_SOURCE_PIXELS = 40_000_000;
  /** Decoders buffer whole source rows, so a single edge is bounded as well as the area. */
  static final int MAX_SOURCE_EDGE = 12_000;
  static final int MAX_WAITING = 4;
  private static final Duration MAX_WAIT = Duration.ofSeconds(10);

  public enum Failure { TOO_LARGE, UNSUPPORTED, UNREADABLE, BUSY }

  public static final class Rejected extends RuntimeException {
    private final Failure failure;
    Rejected(Failure failure) { super(failure.name()); this.failure = failure; }
    public Failure failure() { return failure; }
  }

  public record Processed(byte[] bytes, String contentType) {}

  /** One permit: the image being decoded and resized. */
  private final Semaphore working;
  /** The image being worked on plus those allowed to wait for it; anything beyond is refused at once. */
  private final Semaphore admitted;
  private final Duration maxWait;

  public ImageProcessor() {
    this(new Semaphore(1, true), MAX_WAITING, MAX_WAIT);
  }

  ImageProcessor(Semaphore working, int maxWaiting, Duration maxWait) {
    this.working = working;
    this.admitted = new Semaphore(1 + maxWaiting);
    this.maxWait = maxWait;
  }

  public Processed process(byte[] input) {
    if (input == null || input.length == 0 || input.length > MAX_BYTES) throw new Rejected(Failure.TOO_LARGE);
    if (!jpeg(input) && !png(input)) throw new Rejected(Failure.UNSUPPORTED);
    if (jpeg(input)) requireBoundedDecoding(input);
    if (!admitted.tryAcquire()) throw new Rejected(Failure.BUSY);
    try {
      if (!working.tryAcquire(maxWait.toMillis(), TimeUnit.MILLISECONDS)) throw new Rejected(Failure.BUSY);
      try {
        return reencode(input);
      } finally {
        working.release();
      }
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new Rejected(Failure.BUSY);
    } finally {
      admitted.release();
    }
  }

  /** Refused before the file takes a place in the line. */
  private static void requireBoundedDecoding(byte[] jpeg) {
    var structure = JpegStructure.of(jpeg);
    if (structure == null || !structure.withinLimits()) throw new Rejected(Failure.UNREADABLE);
  }

  private static Processed reencode(byte[] input) {
    Decoded decoded = decode(input);
    // The output size follows the original dimensions, not the subsampled ones.
    double scale = Math.min(1.0, (double) MAX_EDGE / Math.max(decoded.width(), decoded.height()));
    int w = Math.max(1, (int) Math.round(decoded.width() * scale));
    int h = Math.max(1, (int) Math.round(decoded.height() * scale));
    int orientation = jpeg(input) ? ExifOrientation.of(input) : ExifOrientation.UPRIGHT;
    boolean sideways = ExifOrientation.swapsEdges(orientation);
    var target = new BufferedImage(sideways ? h : w, sideways ? w : h, BufferedImage.TYPE_INT_RGB);
    Graphics2D g = target.createGraphics();
    try {
      g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR);
      g.setRenderingHint(RenderingHints.KEY_RENDERING, RenderingHints.VALUE_RENDER_QUALITY);
      g.setColor(Color.WHITE); // transparent PNG areas become white
      g.fillRect(0, 0, target.getWidth(), target.getHeight());
      g.transform(ExifOrientation.transform(orientation, w, h));
      g.drawImage(decoded.image(), 0, 0, w, h, null);
    } finally {
      g.dispose();
    }
    return new Processed(jpegBytes(target), "image/jpeg");
  }

  /** The decoded (possibly subsampled) pixels and the dimensions of the original. */
  record Decoded(BufferedImage image, int width, int height) {}

  /**
   * Reads the header dimensions first, so a small file cannot expand into a huge bitmap, then keeps only
   * every n-th pixel so that the longer edge stays between {@value #MAX_EDGE} and twice that.
   */
  static Decoded decode(byte[] input) {
    // Held in memory: some decoders seek constantly, which is very slow on the default file-backed stream.
    try (var stream = new MemoryCacheImageInputStream(new ByteArrayInputStream(input))) {
      var readers = ImageIO.getImageReaders(stream);
      if (!readers.hasNext()) throw new Rejected(Failure.UNREADABLE);
      var reader = readers.next();
      try {
        reader.setInput(stream, true, true);
        int width = reader.getWidth(0), height = reader.getHeight(0);
        if (width > MAX_SOURCE_EDGE || height > MAX_SOURCE_EDGE || (long) width * height > MAX_SOURCE_PIXELS)
          throw new Rejected(Failure.UNREADABLE);
        int step = Math.max(1, Math.max(width, height) / MAX_EDGE);
        var param = reader.getDefaultReadParam();
        param.setSourceSubsampling(step, step, 0, 0);
        // A second bound, should a file ever hold more scans than its markers show.
        param.setSourceProgressivePasses(0, JpegStructure.MAX_SCANS);
        return new Decoded(reader.read(0, param), width, height);
      } finally {
        reader.dispose();
      }
    } catch (Rejected e) {
      throw e;
    } catch (IOException | RuntimeException e) {
      throw new Rejected(Failure.UNREADABLE);
    }
  }

  private static byte[] jpegBytes(BufferedImage image) {
    var writer = ImageIO.getImageWritersByFormatName("jpeg").next();
    var out = new ByteArrayOutputStream();
    try (var stream = ImageIO.createImageOutputStream(out)) {
      writer.setOutput(stream);
      var param = writer.getDefaultWriteParam();
      param.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);
      param.setCompressionQuality(0.85f);
      writer.write(null, new IIOImage(image, null, null), param);
    } catch (IOException e) {
      throw new Rejected(Failure.UNREADABLE);
    } finally {
      writer.dispose();
    }
    return out.toByteArray();
  }

  static boolean jpeg(byte[] b) {
    return b.length > 3 && (b[0] & 0xff) == 0xff && (b[1] & 0xff) == 0xd8 && (b[2] & 0xff) == 0xff;
  }

  static boolean png(byte[] b) {
    return b.length > 8 && (b[0] & 0xff) == 0x89 && b[1] == 'P' && b[2] == 'N' && b[3] == 'G';
  }
}
