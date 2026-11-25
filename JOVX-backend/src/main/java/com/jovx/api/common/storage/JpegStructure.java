package com.jovx.api.common.storage;

/**
 * What a JPEG asks of the decoder, read from its markers without decoding. A file that is progressive or
 * split into several scans makes the decoder keep every coefficient in native memory (outside the Java
 * heap) and pass over the whole picture once per scan, so both the size and the number of scans are bounded.
 *
 * <p>Markers are found the way the decoder (libjpeg) finds them: anything before an 0xFF is skipped, runs of
 * 0xFF are fill, and 0xFF 0x00 is a data byte. That covers the compressed data after each scan header,
 * including its restart markers.
 *
 * @param pixels width times height of the frame
 * @param components colour components of the frame
 * @param progressive whether the frame is progressive
 * @param scans number of scan headers before the end of the image
 * @param componentsInFirstScan components carried by the first scan
 */
record JpegStructure(long pixels, int components, boolean progressive, int scans, int componentsInFirstScan) {
  /** Largest picture the decoder may have to hold whole; about 64 MB of native memory at worst. */
  static final long MAX_BUFFERED_PIXELS = 8_000_000;
  /** Ordinary progressive encoders write about ten scans. */
  static final int MAX_SCANS = 40;

  private static final int TEM = 0x01, SOF0 = 0xc0, SOF1 = 0xc1, SOF2 = 0xc2, DHT = 0xc4, JPG = 0xc8, DAC = 0xcc;
  private static final int RST0 = 0xd0, SOI = 0xd8, EOI = 0xd9, SOS = 0xda;

  /** True when every pass of the decoder stays within the limits above. */
  boolean withinLimits() {
    boolean buffered = progressive || scans > 1 || componentsInFirstScan < components;
    return components <= 3 && scans <= MAX_SCANS && (!buffered || pixels <= MAX_BUFFERED_PIXELS);
  }

  /**
   * Null when the file is not one this server decodes: a broken segment, no frame or more than one, or a
   * coding other than Huffman sequential and progressive.
   */
  static JpegStructure of(byte[] jpeg) {
    long pixels = -1;
    int components = 0, scans = 0, first = 0;
    boolean progressive = false;
    int at = 2;
    while (true) {
      while (at < jpeg.length && (jpeg[at] & 0xff) != 0xff) at++;
      while (at < jpeg.length && (jpeg[at] & 0xff) == 0xff) at++;
      if (at >= jpeg.length) break;
      int marker = jpeg[at++] & 0xff;
      if (marker == 0 || marker == TEM || marker == SOI || (marker >= RST0 && marker < RST0 + 8)) continue;
      if (marker == EOI) break;
      if (at + 2 > jpeg.length) return null;
      int length = (jpeg[at] & 0xff) << 8 | (jpeg[at + 1] & 0xff);
      if (length < 2 || at + length > jpeg.length) return null;
      if (marker >= SOF0 && marker <= 0xcf && marker != DHT && marker != JPG && marker != DAC) {
        if (pixels >= 0 || (marker != SOF0 && marker != SOF1 && marker != SOF2) || length < 8) return null;
        int height = (jpeg[at + 3] & 0xff) << 8 | (jpeg[at + 4] & 0xff);
        int width = (jpeg[at + 5] & 0xff) << 8 | (jpeg[at + 6] & 0xff);
        pixels = (long) width * height;
        components = jpeg[at + 7] & 0xff;
        progressive = marker == SOF2;
      } else if (marker == SOS) {
        if (length < 3) return null;
        if (scans++ == 0) first = jpeg[at + 2] & 0xff;
      }
      at += length;
    }
    return pixels < 0 || scans == 0 ? null : new JpegStructure(pixels, components, progressive, scans, first);
  }
}
