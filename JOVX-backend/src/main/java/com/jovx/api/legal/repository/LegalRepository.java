package com.jovx.api.legal.repository;

import com.jovx.api.legal.model.LegalModels.DocumentVersion;
import com.jovx.api.legal.model.LegalModels.LegalKey;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
@Profile("local-postgres")
public class LegalRepository {
  private static final String COLUMNS = "document_key,locale,version,title,body,published_at,published_by";
  private final JdbcTemplate jdbc;

  public LegalRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  /** The newest version in {@code locale}; when that locale has none, the newest in {@code fallback}. */
  public Optional<DocumentVersion> current(LegalKey key, String locale, String fallback) {
    return jdbc.query(
            "SELECT " + COLUMNS + " FROM legal_document_versions WHERE document_key=? AND locale IN (?,?)"
                + " ORDER BY (locale=?) DESC, version DESC LIMIT 1",
            (r, i) -> map(r),
            key.value(),
            locale,
            fallback,
            locale)
        .stream()
        .findFirst();
  }

  /** The newest version of exactly this locale. */
  public Optional<DocumentVersion> latest(LegalKey key, String locale) {
    return current(key, locale, locale);
  }

  /** The newest version of every published (key, locale) pair. */
  public List<DocumentVersion> currentVersions() {
    return jdbc.query(
        "SELECT DISTINCT ON (document_key, locale) " + COLUMNS + " FROM legal_document_versions"
            + " ORDER BY document_key, locale, version DESC",
        (r, i) -> map(r));
  }

  /** Newest first, only versions below {@code before}. */
  public List<DocumentVersion> history(LegalKey key, String locale, int before, int limit) {
    return jdbc.query(
        "SELECT " + COLUMNS + " FROM legal_document_versions WHERE document_key=? AND locale=? AND version<?"
            + " ORDER BY version DESC LIMIT ?",
        (r, i) -> map(r),
        key.value(),
        locale,
        before,
        limit);
  }

  /** Serializes publications of one document until the transaction ends, also before its first version. */
  public void lock(LegalKey key, String locale) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", "legal:" + key.value() + ":" + locale);
  }

  public void insert(DocumentVersion d) {
    jdbc.update(
        "INSERT INTO legal_document_versions(" + COLUMNS + ") VALUES (?,?,?,?,?,?,?)",
        d.key().value(),
        d.locale(),
        d.version(),
        d.title(),
        d.body(),
        Timestamp.from(d.publishedAt()),
        d.publishedBy() == null ? null : d.publishedBy().toString());
  }

  private static DocumentVersion map(ResultSet r) throws SQLException {
    String publisher = r.getString("published_by");
    return new DocumentVersion(
        LegalKey.parse(r.getString("document_key")).orElseThrow(),
        r.getString("locale"),
        r.getInt("version"),
        r.getString("title"),
        r.getString("body"),
        r.getTimestamp("published_at").toInstant(),
        publisher == null ? null : UUID.fromString(publisher));
  }
}
