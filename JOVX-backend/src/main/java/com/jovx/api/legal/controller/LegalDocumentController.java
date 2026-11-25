package com.jovx.api.legal.controller;

import com.jovx.api.legal.dto.LegalDtos.*;
import com.jovx.api.legal.service.LegalDocumentService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

@RestController
@Profile("local-postgres")
public class LegalDocumentController {
  private static final String MANAGE = "hasRole('SUPER_ADMIN') or hasAuthority('legal.manage')";
  private final LegalDocumentService documents;

  public LegalDocumentController(LegalDocumentService documents) {
    this.documents = documents;
  }

  /** Public: readable before signing in. */
  @GetMapping("/api/v1/public/legal-documents/{key}")
  @Operation(summary = "Read the current terms or privacy policy",
      description = "key is 'terms' or 'privacy', otherwise 404 LEGAL_DOCUMENT_NOT_FOUND. locale is 'ar' (default),"
          + " 'ku' or 'en'; a locale that is not published, or not one of these, is answered in Arabic, and the"
          + " response's locale names the language served. body is plain text with a blank line between paragraphs.")
  public LegalDocumentView readLegalDocument(
      @PathVariable String key, @RequestParam(required = false) String locale) {
    return documents.published(key, locale);
  }

  @GetMapping("/api/v1/admin/legal-documents")
  @PreAuthorize(MANAGE)
  @Operation(summary = "List the current version of every published legal document and locale")
  public List<AdminLegalDocumentView> listLegalDocuments(JwtAuthenticationToken actor) {
    return documents.currentVersions(id(actor), sid(actor));
  }

  @GetMapping("/api/v1/admin/legal-documents/{key}/versions")
  @PreAuthorize(MANAGE)
  @Operation(summary = "Read the version history of one legal document",
      description = "Up to 20 versions of one locale, newest first; pass before=<oldest version received> for older"
          + " ones. 404 LEGAL_DOCUMENT_NOT_FOUND; 400 UNSUPPORTED_LOCALE.")
  public List<AdminLegalDocumentView> legalDocumentVersions(
      JwtAuthenticationToken actor,
      @PathVariable String key,
      @RequestParam(defaultValue = "ar") String locale,
      @RequestParam(required = false) Integer before) {
    return documents.history(id(actor), sid(actor), key, locale, before);
  }

  @PutMapping("/api/v1/admin/legal-documents/{key}")
  @PreAuthorize(MANAGE)
  @Operation(summary = "Publish a new version of a legal document",
      description = "Creates version expectedVersion+1 (expectedVersion 0 publishes a locale for the first time)."
          + " 409 LEGAL_DOCUMENT_VERSION_CONFLICT if another version was published meanwhile. Repeating the same"
          + " publication returns the existing version without creating another. Title up to 200 characters, body up"
          + " to 50000 once surrounding blank space is trimmed and line endings are turned into line feeds."
          + " 400 INVALID_REQUEST, UNSUPPORTED_LOCALE, LEGAL_TITLE_INVALID or LEGAL_BODY_INVALID;"
          + " 404 LEGAL_DOCUMENT_NOT_FOUND.")
  public AdminLegalDocumentView publishLegalDocument(
      JwtAuthenticationToken actor, @PathVariable String key, @Valid @RequestBody PublishRequest body) {
    return documents.publish(id(actor), sid(actor), key, body);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
