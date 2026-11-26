package com.jovx.api.legal.model;

import java.time.Instant;
import java.util.Arrays;
import java.util.Optional;
import java.util.UUID;

public final class LegalModels {
  private LegalModels() {}

  /** The only documents there are; {@code value} is the form used in URLs and storage. */
  public enum LegalKey {
    TERMS("terms"),
    PRIVACY("privacy");

    private final String value;

    LegalKey(String value) {
      this.value = value;
    }

    public String value() {
      return value;
    }

    /** Exact match: "Terms" is not a document. */
    public static Optional<LegalKey> parse(String value) {
      return Arrays.stream(values()).filter(k -> k.value.equals(value)).findFirst();
    }
  }

  /** One immutable publication. {@code publishedBy} is null for the text seeded by the database. */
  public record DocumentVersion(
      LegalKey key, String locale, int version, String title, String body, Instant publishedAt, UUID publishedBy) {}
}
