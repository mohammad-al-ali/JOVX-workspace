package com.jovx.api.legal;

import static org.junit.jupiter.api.Assertions.*;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;

/**
 * The Arabic terms seeded by V20 must be the text the Member app carries, character for character. Skipped
 * once the app no longer carries the text, or when only the backend folder is checked out.
 *
 * <p>The privacy policy is not compared: it was revised after V20 (published through the API, and in the
 * app's bundled copy), while an applied migration keeps its original text.
 */
class LegalSeedTextTest {
  static final Path DART =
      Path.of("..", "JOVX-Member", "lib", "features", "account", "presentation", "legal_document_screen.dart");
  static final Path SQL = Path.of("src", "main", "resources", "db", "postgresql", "V20__legal_documents.sql");

  @Test
  void theSeededTermsAreTheAppText() throws IOException {
    compare("terms", "_terms", "الشروط والأحكام");
  }

  static void compare(String key, String constant, String title) throws IOException {
    assumeTrue(Files.exists(DART), "Member app sources are not present");
    // Runs are matched possessively: one regex step per character overflows the stack on text this long.
    var dart = Pattern.compile("const " + constant + " = \"((?:[^\"\\\\\\r\\n]++|\\\\.)*+)\";")
        .matcher(Files.readString(DART, StandardCharsets.UTF_8));
    assumeTrue(dart.find(), "The Member app no longer declares " + constant);

    var row = Pattern.compile(
            "\\('" + key + "','ar',1,'((?:[^']++|'')*+)',\\s*E'((?:[^'\\\\]++|''|\\\\.)*+)',")
        .matcher(Files.readString(SQL, StandardCharsets.UTF_8));
    assertTrue(row.find(), "V20 seeds " + key);
    String seeded = unescape(row.group(2).replace("''", "'"), "");

    assertEquals(title, row.group(1));
    assertEquals(unescape(dart.group(1), "$"), seeded);
    assertTrue(seeded.startsWith(title + "\n\n"));
    assertTrue(seeded.endsWith("24 أغسطس 2026"));
  }

  /**
   * Decodes the escapes both languages share. Anything else fails rather than being guessed, as does a
   * character of {@code forbidden} left unescaped (a Dart interpolation).
   */
  static String unescape(String literal, String forbidden) {
    var text = new StringBuilder();
    for (int i = 0; i < literal.length(); i++) {
      char c = literal.charAt(i);
      if (c != '\\') {
        assertEquals(-1, forbidden.indexOf(c), "unescaped " + c);
        text.append(c);
        continue;
      }
      char next = literal.charAt(++i);
      switch (next) {
        case 'n' -> text.append('\n');
        case '\\', '\'', '"', '$' -> text.append(next);
        default -> fail("unsupported escape \\" + next);
      }
    }
    return text.toString();
  }
}
