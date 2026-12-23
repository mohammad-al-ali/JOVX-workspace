package com.jovx.api.ads.model;

/** What administration may write in the points banner (owner decisions 2026-12-20). */
public final class PointsBannerRules {
  private PointsBannerRules() {}

  public static final int MAX_TITLE = 60;
  public static final int MAX_TEXT = 140;
  /**
   * Where the banner's pictures live: the folder name is a fixed id in place of a campaign id, so the ads public image
   * route and its guest-readable rule already serve them, and the storage key format needs no change.
   */
  public static final String IMAGE_PREFIX = "ads/00000000-0000-0000-0000-00000000b001/";

  /** Blank (or null) becomes empty; otherwise the text without surrounding spaces. */
  public static String normalized(String text) {
    return text == null ? "" : text.strip();
  }

  /** At most {@code max} characters on one line (no control characters); empty is allowed here. */
  public static boolean fits(String text, int max) {
    return text.length() <= max && text.codePoints().noneMatch(Character::isISOControl);
  }
}
