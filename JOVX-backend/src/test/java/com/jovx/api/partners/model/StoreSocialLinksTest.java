package com.jovx.api.partners.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.partners.model.StoreSocialLinks.Normalized;
import java.util.List;
import java.util.function.Function;
import org.junit.jupiter.api.Test;

/** Owner decision 2026-12-23: the store's Instagram, Facebook and website links. */
class StoreSocialLinksTest {
  private static void valid(Function<String, Normalized> check, String input, String stored) {
    var n = check.apply(input);
    assertNull(n.failure(), input);
    assertEquals(stored, n.value(), input);
  }

  private static void invalid(Function<String, Normalized> check, String code, String input) {
    var n = check.apply(input);
    assertEquals(code, n.failure(), String.valueOf(input));
    assertNull(n.value());
  }

  @Test
  void absentKeepsAndBlankClearsAndALinkIsTrimmed() {
    for (Function<String, Normalized> check :
        List.<Function<String, Normalized>>of(StoreSocialLinks::instagram, StoreSocialLinks::facebook, StoreSocialLinks::website)) {
      valid(check, null, null);
      valid(check, "", "");
      valid(check, "   \t ", "");
    }
    valid(StoreSocialLinks::instagram, "  https://instagram.com/jovx_store  ", "https://instagram.com/jovx_store");
  }

  @Test
  void instagramMustBeOnInstagram() {
    for (String ok : List.of("https://instagram.com/a", "http://www.instagram.com/a/?hl=ar", "https://m.instagram.com/a",
        "HTTPS://WWW.INSTAGRAM.COM/a", "https://instagram.com:443/a", "https://instagram.com"))
      valid(StoreSocialLinks::instagram, ok, ok);
    for (String bad : List.of("https://facebook.com/a", "https://notinstagram.com/a", "https://instagram.com.evil.io/a",
        "https://evil.io/instagram.com", "instagram.com/a", "ftp://instagram.com/a", "javascript:alert(1)",
        "https://user@instagram.com/a", "https://user:pw@instagram.com/a", "https://instagram.com@evil.io/a",
        "https://instagram.com:99999/a", "https:///a", "https://", "https://insta gram.com/a", "https://instagram.com/a b",
        "https://instagram.com\\@evil.io", "https://[::1]/a", "//instagram.com/a"))
      invalid(StoreSocialLinks::instagram, StoreSocialLinks.INVALID_INSTAGRAM, bad);
  }

  @Test
  void facebookMustBeOnFacebookFbComOrFbMe() {
    for (String ok : List.of("https://facebook.com/a", "https://www.facebook.com/a.b", "https://fb.com/a",
        "https://fb.me/a", "https://m.facebook.com/a", "https://web.facebook.com/a"))
      valid(StoreSocialLinks::facebook, ok, ok);
    for (String bad : List.of("https://instagram.com/a", "https://facebook.org/a", "https://myfb.com/a",
        "https://facebook.com.evil.io/a", "https://x@facebook.com/a"))
      invalid(StoreSocialLinks::facebook, StoreSocialLinks.INVALID_FACEBOOK, bad);
  }

  @Test
  void aWebsiteIsAnyPublicHostName() {
    for (String ok : List.of("https://mystore.com", "http://shop.example.com/path?q=1#x", "https://my-store.sy",
        "https://www.متجر.com/", "https://xn--mgbkt9eckr.com"))
      assertNull(StoreSocialLinks.website(ok).failure(), ok);
    for (String bad : List.of("http://localhost", "http://localhost:8080/a", "https://127.0.0.1", "https://10.0.0.5/a",
        "https://192.168.1.1", "https://169.254.169.254/latest", "https://[::1]/", "https://[2001:db8::1]/", "https://0x7f.1",
        "https://2130706433", "https://intranet", "https://router.local", "https://printer.lan", "https://db.internal",
        "https://app.localhost", "https://x.test", "https://user@mystore.com", "https://user:pw@mystore.com",
        "mystore.com", "ftp://mystore.com", "https://-bad.com", "https://bad-.com", "https://a..com", "https://",
        "https://mystore.com:0x50", "https://my store.com", "https://mystore.com/a\nb", "https://1.2.3.4.5",
        "file:///etc/passwd", "data:text/html,x", "https://." ))
      invalid(StoreSocialLinks::website, StoreSocialLinks.INVALID_WEBSITE, bad);
  }

  @Test
  void theLengthLimitIs300AfterTrimming() {
    String prefix = "https://instagram.com/";
    String exact = prefix + "a".repeat(300 - prefix.length());
    valid(StoreSocialLinks::instagram, "  " + exact + "  ", exact);
    invalid(StoreSocialLinks::instagram, StoreSocialLinks.INVALID_INSTAGRAM, exact + "a");
  }
}
