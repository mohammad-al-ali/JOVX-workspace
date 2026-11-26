package com.jovx.api.legal.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.legal.dto.LegalDtos;
import com.jovx.api.legal.dto.LegalDtos.*;
import com.jovx.api.legal.model.LegalModels.DocumentVersion;
import com.jovx.api.legal.model.LegalModels.LegalKey;
import com.jovx.api.legal.repository.LegalRepository;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.temporal.ChronoUnit;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The published terms and privacy policy. Anyone reads them; SUPER_ADMIN, or ADMIN with
 * {@code legal.manage}, publishes. A publication is a new immutable version, never an edit.
 */
@Service
@Profile("local-postgres")
public class LegalDocumentService {
  static final String PERMISSION = "legal.manage";
  /** Served when the requested language has not been published. */
  static final String DEFAULT_LOCALE = "ar";
  private static final Set<String> LOCALES = Set.of("ar", "ku", "en");
  static final int HISTORY_PAGE = 20;

  private final LegalRepository repository;
  private final TransactionTemplate tx;
  private final AdministrationAccess access;
  private final Clock clock;

  public LegalDocumentService(
      LegalRepository repository,
      @Qualifier("legalTransactions") TransactionTemplate tx,
      AdministrationAccess access,
      Clock clock) {
    this.repository = repository;
    this.tx = tx;
    this.access = access;
    this.clock = clock;
  }

  /** Public. An unpublished or unknown locale falls back to Arabic; the answer names the locale served. */
  public LegalDocumentView published(String key, String locale) {
    var document = key(key);
    // Anything outside the supported set never reaches the database.
    String wanted = locale != null && LOCALES.contains(locale) ? locale : DEFAULT_LOCALE;
    return repository
        .current(document, wanted, DEFAULT_LOCALE)
        .map(LegalDocumentView::of)
        .orElseThrow(() -> error(Kind.NOT_FOUND, "LEGAL_DOCUMENT_NOT_FOUND"));
  }

  /** The current version of every published document and language. */
  public List<AdminLegalDocumentView> currentVersions(UUID actor, UUID sid) {
    return tx.execute(
        s -> {
          access.require(actor, sid, PERMISSION);
          return repository.currentVersions().stream().map(AdminLegalDocumentView::of).toList();
        });
  }

  /** Up to {@value #HISTORY_PAGE} versions, newest first; pass the oldest version seen as {@code before}. */
  public List<AdminLegalDocumentView> history(UUID actor, UUID sid, String key, String locale, Integer before) {
    return tx.execute(
        s -> {
          access.require(actor, sid, PERMISSION);
          var document = key(key);
          return repository
              .history(document, supported(locale), before == null ? Integer.MAX_VALUE : before, HISTORY_PAGE)
              .stream()
              .map(AdminLegalDocumentView::of)
              .toList();
        });
  }

  /**
   * Publishes the next version if {@code expectedVersion} is still the current one. Sending the
   * current text again, naming either the current version or the one it replaced (a retry whose
   * answer was lost), returns the current version and records nothing.
   */
  public AdminLegalDocumentView publish(UUID actor, UUID sid, String key, PublishRequest request) {
    return tx.execute(
        s -> {
          access.require(actor, sid, PERMISSION);
          var document = key(key);
          String locale = supported(request.locale());
          String title = title(request.title());
          String body = body(request.body());
          int expected = request.expectedVersion();
          repository.lock(document, locale);
          var latest = repository.latest(document, locale);
          int current = latest.map(DocumentVersion::version).orElse(0);
          if (latest.isPresent()
              && (expected == current || expected == current - 1)
              && latest.get().title().equals(title)
              && latest.get().body().equals(body))
            return AdminLegalDocumentView.of(latest.get());
          if (expected != current) throw error(Kind.CONFLICT, "LEGAL_DOCUMENT_VERSION_CONFLICT");
          var next =
              new DocumentVersion(
                  document, locale, current + 1, title, body,
                  clock.instant().truncatedTo(ChronoUnit.MICROS), actor);
          repository.insert(next);
          return AdminLegalDocumentView.of(next);
        });
  }

  private static LegalKey key(String value) {
    return LegalKey.parse(value).orElseThrow(() -> error(Kind.NOT_FOUND, "LEGAL_DOCUMENT_NOT_FOUND"));
  }

  private static String supported(String locale) {
    if (locale == null || !LOCALES.contains(locale)) throw error(Kind.INVALID, "UNSUPPORTED_LOCALE");
    return locale;
  }

  private static String title(String value) {
    String title = value.strip();
    if (title.isEmpty() || title.length() > LegalDtos.MAX_TITLE || !plainText(title, false))
      throw error(Kind.INVALID, "LEGAL_TITLE_INVALID");
    return title;
  }

  /** Line endings are stored as {@code \n}, so the same text sent from any device compares equal. */
  private static String body(String value) {
    String body = value.replace("\r\n", "\n").replace('\r', '\n').strip();
    if (body.isEmpty() || body.length() > LegalDtos.MAX_BODY || !plainText(body, true))
      throw error(Kind.INVALID, "LEGAL_BODY_INVALID");
    return body;
  }

  /** No control characters (the database cannot store NUL) and no broken surrogate pairs. */
  private static boolean plainText(String value, boolean multiline) {
    return value
        .codePoints()
        .allMatch(
            c -> (multiline && (c == '\n' || c == '\t'))
                || (!Character.isISOControl(c) && Character.getType(c) != Character.SURROGATE));
  }

  private static DomainException error(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
