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
 * <p>Only the markers of an ordinary Huffman-coded picture are accepted, and each table, restart, frame and
 * scan segment must be exactly as long as its content. The decoder does not honour the declared length of
 * every other segment (while looking for a restart marker it searches straight into a reserved one, and it
 * reads a quantisation table to its own end), so scan headers could otherwise hide where this reader skips.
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

  private static final int TEM = 0x01, SOF0 = 0xc0, SOF1 = 0xc1, SOF2 = 0xc2, DHT = 0xc4;
  private static final int RST0 = 0xd0, SOI = 0xd8, EOI = 0xd9, SOS = 0xda, DQT = 0xdb, DRI = 0xdd;
  private static final int APP0 = 0xe0, APP15 = 0xef, COM = 0xfe;

  /** True when every pass of the decoder stays within the limits above. */
  boolean withinLimits() {
    boolean buffered = progressive || scans > 1 || componentsInFirstScan < components;
    return components <= 3 && scans <= MAX_SCANS && (!buffered || pixels <= MAX_BUFFERED_PIXELS);
  }

  /**
   * Null when the file is not one this server decodes: a broken segment, a marker outside the accepted set,
   * no frame or more than one, or a coding other than Huffman sequential and progressive.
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
      if (marker == SOF0 || marker == SOF1 || marker == SOF2) {
        if (pixels >= 0 || length < 8 || length != 8 + 3 * (jpeg[at + 7] & 0xff)) return null;
        int height = (jpeg[at + 3] & 0xff) << 8 | (jpeg[at + 4] & 0xff);
        int width = (jpeg[at + 5] & 0xff) << 8 | (jpeg[at + 6] & 0xff);
        pixels = (long) width * height;
        components = jpeg[at + 7] & 0xff;
        progressive = marker == SOF2;
      } else if (marker == SOS) {
        if (length < 3 || length != 6 + 2 * (jpeg[at + 2] & 0xff)) return null;
        if (scans++ == 0) first = jpeg[at + 2] & 0xff;
      } else if (marker == DQT) {
        if (!quantisationTables(jpeg, at + 2, at + length)) return null;
      } else if (marker == DHT) {
        if (!huffmanTables(jpeg, at + 2, at + length)) return null;
      } else if (marker == DRI) {
        if (length != 4) return null;
      } else if (marker != COM && (marker < APP0 || marker > APP15)) {
        return null;
      }
      at += length;
    }
    return pixels < 0 || scans == 0 ? null : new JpegStructure(pixels, components, progressive, scans, first);
  }

  /** Whole tables of 64 entries, one or two bytes each, ending exactly where the segment ends. */
  private static boolean quantisationTables(byte[] jpeg, int at, int end) {
    while (at < end) at += (jpeg[at] & 0xf0) == 0 ? 65 : 129;
    return at == end;
  }

  /** Whole tables (16 code counts, then that many values), ending exactly where the segment ends. */
  private static boolean huffmanTables(byte[] jpeg, int at, int end) {
    while (at + 17 <= end) {
      int values = 0;
      for (int i = 1; i <= 16; i++) values += jpeg[at + i] & 0xff;
      if (values > 256) return false;
      at += 17 + values;
    }
    return at == end;
  }
}
