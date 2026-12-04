package com.jovx.api.partners.repository;

import com.jovx.api.partners.model.StoreCategories.*;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** The store categories (V1 table, administration columns from V35) and their administration events. */
@Repository
@Profile("local-postgres")
public class StoreCategoryRepository {
  private static final String CATEGORY = "SELECT k.id,k.name,k.sort_order,k.hidden,k.icon_key,k.request_id FROM categories k";
  /** Listed: the visibility rule of the public stores list (active store of an active partner). */
  private static final String WITH_COUNTS =
      "SELECT k.id,k.name,k.sort_order,k.hidden,k.icon_key,k.request_id,COUNT(s.id),"
          + "COUNT(s.id) FILTER (WHERE s.status='ACTIVE' AND p.status='ACTIVE') FROM categories k"
          + " LEFT JOIN partner_stores s ON s.category_id=k.id LEFT JOIN partner_owners p ON p.id=s.partner_id";
  private final JdbcTemplate jdbc;

  public StoreCategoryRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  /** Serializes every category write (names are unique ignoring Arabic normalization, the order is one list). */
  public void lockCategories() {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", "store-categories");
  }

  /** Every category, hidden ones included, in display order, with its store counts. */
  public List<CategoryWithCounts> all() {
    return jdbc.query(WITH_COUNTS + " GROUP BY k.id ORDER BY k.sort_order,k.id", (r, i) -> withCounts(r));
  }

  public Optional<CategoryWithCounts> withCounts(UUID id) {
    return first(jdbc.query(WITH_COUNTS + " WHERE k.id=? GROUP BY k.id", (r, i) -> withCounts(r), id.toString()));
  }

  /** Locks the row: a store being created in it waits, and so does a concurrent change. */
  public Optional<Category> lock(UUID id) {
    return first(jdbc.query(CATEGORY + " WHERE k.id=? FOR UPDATE", (r, i) -> category(r), id.toString()));
  }

  public Optional<Category> byRequest(UUID requestId) {
    return first(jdbc.query(CATEGORY + " WHERE k.request_id=?", (r, i) -> category(r), requestId.toString()));
  }

  /**
   * A category whose name is the same once Arabic normalized ({@code jovx_ar_norm}: case, surrounding and repeated
   * spaces, diacritics, tatweel, hamza forms, alef maqsura and taa marbuta), other than {@code except}.
   */
  public Optional<Category> sameName(String name, UUID except) {
    return first(jdbc.query(CATEGORY + " WHERE jovx_ar_norm(k.name)=jovx_ar_norm(?) AND k.id<>? ORDER BY k.id",
        (r, i) -> category(r), name, except == null ? "" : except.toString()));
  }

  /** Visible, not hidden, after the last category (the column default draws the next order). */
  public void insert(UUID id, UUID requestId, String name) {
    jdbc.update("INSERT INTO categories(id,name,request_id) VALUES (?,?,?)", id.toString(), name,
        requestId == null ? null : requestId.toString());
  }

  public void rename(UUID id, String name) {
    jdbc.update("UPDATE categories SET name=? WHERE id=?", name, id.toString());
  }

  public void setHidden(UUID id, boolean hidden) {
    jdbc.update("UPDATE categories SET hidden=? WHERE id=?", hidden, id.toString());
  }

  public void setIcon(UUID id, String key) {
    jdbc.update("UPDATE categories SET icon_key=? WHERE id=?", key, id.toString());
  }

  public void setOrder(UUID id, int sortOrder) {
    jdbc.update("UPDATE categories SET sort_order=? WHERE id=?", sortOrder, id.toString());
  }

  /** Any store at all, whatever its status or its partner's. */
  public boolean hasStores(UUID id) {
    return Boolean.TRUE.equals(jdbc.queryForObject(
        "SELECT EXISTS(SELECT 1 FROM partner_stores WHERE category_id=?)", Boolean.class, id.toString()));
  }

  public void delete(UUID id) {
    jdbc.update("DELETE FROM categories WHERE id=?", id.toString());
  }

  /**
   * The public list: visible categories with at least one listed store (active store of an active partner), in
   * display order.
   */
  public List<ListedCategory> listed() {
    return jdbc.query(
        "SELECT k.id,k.name,k.icon_key,COUNT(*) FROM categories k JOIN partner_stores s ON s.category_id=k.id"
            + " JOIN partner_owners p ON p.id=s.partner_id WHERE NOT k.hidden AND s.status='ACTIVE'"
            + " AND p.status='ACTIVE' GROUP BY k.id ORDER BY k.sort_order,k.id",
        (r, i) -> new ListedCategory(uuid(r.getString(1)), r.getString(2), r.getString(3), r.getInt(4)));
  }

  /** category and name are null only for CATEGORIES_REORDERED; previousName only for CATEGORY_RENAMED. */
  public void audit(UUID category, String name, String previousName, UUID actor, String action, Instant now) {
    jdbc.update(
        "INSERT INTO category_admin_events(id,category_id,name,previous_name,actor_id,action,created_at)"
            + " VALUES (?,?,?,?,?,?,?)",
        UUID.randomUUID().toString(), category == null ? null : category.toString(), name, previousName,
        actor.toString(), action, Timestamp.from(now));
  }

  private static CategoryWithCounts withCounts(ResultSet r) throws SQLException {
    return new CategoryWithCounts(category(r), r.getInt(7), r.getInt(8));
  }

  private static Category category(ResultSet r) throws SQLException {
    String request = r.getString(6);
    return new Category(uuid(r.getString(1)), r.getString(2), r.getInt(3), r.getBoolean(4), r.getString(5),
        request == null ? null : uuid(request));
  }

  private static UUID uuid(String text) {
    return UUID.fromString(text.strip());
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
