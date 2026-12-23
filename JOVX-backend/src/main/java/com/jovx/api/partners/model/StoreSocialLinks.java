package com.jovx.api.partners.model;

import java.net.IDN;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;

/**
 * The three optional links of a store (owner decision 2026-12-23): Instagram, Facebook and a website. WhatsApp is
 * not here: it stays the partner's contact phone.
 *
 * <p>A value is {@code null} (not sent: keep what is stored), blank (clear it) or a link. A link is trimmed, at most
 * {@value #MAX_LENGTH} characters, {@code http} or {@code https}, has a host name and no user information, and for
 * Instagram and Facebook the host must belong to the network. A website may be any public host name: no
 * {@code localhost}, no address literal (IPv4 or IPv6), no name without a dot or in a private or local zone.
 */
public final class StoreSocialLinks {
  public static final int MAX_LENGTH = 300;
  public static final String INVALID_INSTAGRAM = "INVALID_INSTAGRAM_URL", INVALID_FACEBOOK = "INVALID_FACEBOOK_URL",
      INVALID_WEBSITE = "INVALID_WEBSITE_URL";
  private static final List<String> INSTAGRAM = List.of("instagram.com");
  private static final List<String> FACEBOOK = List.of("facebook.com", "fb.com", "fb.me");
  private static final List<String> PRIVATE_ZONES =
      List.of("localhost", "local", "localdomain", "internal", "intranet", "lan", "home", "corp", "private", "test",
          "invalid", "example", "arpa", "onion");
  private static final Pattern LABEL = Pattern.compile("[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?");
  private static final Pattern TLD = Pattern.compile("[a-z]{2,63}|xn--[a-z0-9-]{1,59}");
  private static final Pattern PORT = Pattern.compile("[0-9]{1,5}");

  private StoreSocialLinks() {}

  /** What a stored value becomes: null keeps it, "" clears it. {@code Normalized} carries the failure code too. */
  public record Normalized(String value, String failure) {}

  public static Normalized instagram(String raw) {
    return check(raw, INSTAGRAM, INVALID_INSTAGRAM);
  }

  public static Normalized facebook(String raw) {
    return check(raw, FACEBOOK, INVALID_FACEBOOK);
  }

  public static Normalized website(String raw) {
    return check(raw, null, INVALID_WEBSITE);
  }

  private static Normalized check(String raw, List<String> networkHosts, String failure) {
    if (raw == null) return new Normalized(null, null);
    String value = raw.strip();
    if (value.isEmpty()) return new Normalized("", null);
    if (value.length() > MAX_LENGTH || value.chars().anyMatch(c -> Character.isWhitespace(c) || Character.isISOControl(c)
        || c == '\\')) return new Normalized(null, failure);
    String host = host(value);
    if (host == null) return new Normalized(null, failure);
    boolean ok = networkHosts != null ? onNetwork(host, networkHosts) : publicHost(host);
    return ok ? new Normalized(value, null) : new Normalized(null, failure);
  }

  /** The lower-case ASCII host of an http(s) link without user information, or null when the link is not one. */
  static String host(String value) {
    String lower = value.toLowerCase(Locale.ROOT);
    int start = lower.startsWith("https://") ? 8 : lower.startsWith("http://") ? 7 : -1;
    if (start < 0) return null;
    int end = start;
    while (end < value.length() && "/?#".indexOf(value.charAt(end)) < 0) end++;
    String authority = value.substring(start, end);
    if (authority.isEmpty() || authority.contains("@") || authority.contains("[") || authority.contains("]"))
      return null;
    int colon = authority.lastIndexOf(':');
    String host = authority;
    if (colon >= 0) {
      host = authority.substring(0, colon);
      String port = authority.substring(colon + 1);
      if (!PORT.matcher(port).matches() || Integer.parseInt(port) > 65535) return null;
    }
    if (host.endsWith(".")) host = host.substring(0, host.length() - 1);
    try {
      host = IDN.toASCII(host, IDN.USE_STD3_ASCII_RULES).toLowerCase(Locale.ROOT);
    } catch (IllegalArgumentException e) {
      return null;
    }
    if (host.isEmpty() || host.length() > 253) return null;
    String[] labels = host.split("\\.", -1);
    for (String label : labels) if (!LABEL.matcher(label).matches()) return null;
    return host;
  }

  private static boolean onNetwork(String host, List<String> domains) {
    return domains.stream().anyMatch(d -> host.equals(d) || host.endsWith("." + d));
  }

  private static boolean publicHost(String host) {
    String[] labels = host.split("\\.");
    if (labels.length < 2 || !TLD.matcher(labels[labels.length - 1]).matches()) return false; // also every IPv4 literal
    return !PRIVATE_ZONES.contains(labels[labels.length - 1]) && !host.equals("localhost");
  }
}
