package com.jovx.api.legal.dto;

import com.jovx.api.legal.model.LegalModels.DocumentVersion;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.UUID;

public final class LegalDtos {
  private LegalDtos() {}

  public static final int MAX_TITLE = 200;
  public static final int MAX_BODY = 50_000;
  /** As sent: CRLF line endings may double the length before they are stored as line feeds. */
  public static final int MAX_BODY_AS_SENT = 2 * MAX_BODY;

  /** Plain text; paragraphs are separated by a blank line. {@code locale} is the language actually served. */
  @Schema(requiredProperties = {"key", "locale", "title", "body", "version", "updatedAt"})
  public record LegalDocumentView(
      String key, String locale, String title, String body, int version, Instant updatedAt) {

    public static LegalDocumentView of(DocumentVersion d) {
      return new LegalDocumentView(
          d.key().value(), d.locale(), d.title(), d.body(), d.version(), d.publishedAt());
    }
  }

  /** A version as administration sees it; {@code publishedBy} is null for the seeded text. */
  @Schema(requiredProperties = {"key", "locale", "title", "body", "version", "updatedAt", "publishedBy"})
  public record AdminLegalDocumentView(
      String key,
      String locale,
      String title,
      String body,
      int version,
      Instant updatedAt,
      @Schema(types = {"string", "null"}, format = "uuid") UUID publishedBy) {

    public static AdminLegalDocumentView of(DocumentVersion d) {
      return new AdminLegalDocumentView(
          d.key().value(), d.locale(), d.title(), d.body(), d.version(), d.publishedAt(), d.publishedBy());
    }
  }

  /** {@code expectedVersion} is the version being replaced, or 0 for a locale never published. */
  public record PublishRequest(
      @NotBlank @Size(max = 5) String locale,
      @NotBlank @Size(max = MAX_TITLE) String title,
      @NotBlank @Size(max = MAX_BODY_AS_SENT) String body,
      @NotNull @Min(0) Integer expectedVersion) {}
}
