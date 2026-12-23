package com.jovx.api.catalog.repository;

import com.jovx.api.catalog.model.CatalogModels.*;
import com.jovx.api.catalog.model.ProductsByPartner;
import com.jovx.api.catalog.model.RecommendedProducts;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

/** Catalog-owned tables only; store and partner facts come through partners::api. */
@Repository
@Profile("local-postgres")
public final class CatalogRepository {
  private static final String PRODUCT_COLUMNS =
      "id,request_id,store_id,partner_id,category_id,name,description,price_amount,currency,member_price_amount,"
          + "points,stock_tracked,stock,review_status,review_reason,published,version,created_at,updated_at";
  /**
   * Where a product matched the (normalized) text: 0 when its own name starts with it, 1 when its name contains it
   * elsewhere, 2 by its description only, 3 only through its store's name. Takes three patterns (prefix, contains,
   * contains: {@link #rankArgs}): last before the page in {@link #search}, right after the WITH clause's arguments
   * in {@link #textRanks}.
   */
  private static final String TEXT_RANK =
      "CASE WHEN jovx_ar_norm(name) LIKE ? THEN 0 WHEN jovx_ar_norm(name) LIKE ? THEN 1"
          + " WHEN jovx_ar_norm(description) LIKE ? THEN 2 ELSE 3 END";
  /**
   * The discount percent as an exact sort key: saving x 10^30 / price, whole part. Prices are at most
   * 10^12, so two different percents never share a key (plain numeric division keeps about 16 digits).
   */
  private static final String PERCENT_KEY =
      "div((price_amount-member_price)::numeric*1000000000000000000000000000000,price_amount::numeric)";
  private final JdbcTemplate jdbc;

  public CatalogRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  // ---- categories ----

  public List<Category> categories(boolean activeOnly) {
    return jdbc.query("SELECT id,name_ar,sort_order,active FROM product_categories"
        + (activeOnly ? " WHERE active" : "") + " ORDER BY sort_order,name_ar", CATEGORY);
  }

  public Optional<Category> category(UUID id) {
    return first(jdbc.query("SELECT id,name_ar,sort_order,active FROM product_categories WHERE id=?", CATEGORY, id.toString()));
  }

  public void insertCategory(Category c) {
    jdbc.update("INSERT INTO product_categories(id,name_ar,sort_order,active) VALUES (?,?,?,?)",
        c.id().toString(), c.name(), c.sortOrder(), c.active());
  }

  public boolean updateCategory(Category c) {
    return jdbc.update("UPDATE product_categories SET name_ar=?,sort_order=?,active=? WHERE id=?",
        c.name(), c.sortOrder(), c.active(), c.id().toString()) == 1;
  }

  // ---- products ----

  public void insertProduct(Product p, UUID actor) {
    jdbc.update("INSERT INTO products(" + PRODUCT_COLUMNS + ",created_by) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
        p.id().toString(), p.requestId().toString(), p.storeId().toString(), p.partnerId().toString(),
        p.categoryId().toString(), p.name(), p.description(), p.priceAmount(), p.currency(), p.memberPriceAmount(),
        p.points(), p.stockTracked(), p.stock(), p.reviewStatus().name(), p.reviewReason(), p.published(),
        p.version(), ts(p.createdAt()), ts(p.updatedAt()), actor.toString());
  }

  public Optional<Product> byRequest(UUID requestId) {
    return first(jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM products WHERE request_id=?", PRODUCT, requestId.toString()));
  }

  public Optional<Product> lock(UUID id) {
    return first(jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM products WHERE id=? AND deleted_at IS NULL FOR UPDATE",
        PRODUCT, id.toString()));
  }

  public Optional<Product> product(UUID id) {
    return first(jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM products WHERE id=? AND deleted_at IS NULL", PRODUCT, id.toString()));
  }

  public List<Product> storeProducts(UUID store) {
    return jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM products WHERE store_id=? AND deleted_at IS NULL ORDER BY name,id",
        PRODUCT, store.toString());
  }

  /**
   * Visible products (approved, published, not deleted) of the listed stores. Member price, filters,
   * order and the total are computed in one query; the store set and each partner minimum come from
   * partners::api, so no other module's table is read here.
   */
  public SearchPage search(List<UUID> stores, List<java.math.BigDecimal> minimums, List<Integer> pointsPercents,
      ProductSearch q, Collection<UUID> storesMatchingText) {
    var matching = matching(stores, minimums, pointsPercents, q, storesMatchingText);
    String order = switch (q.sort()) {
      case NEWEST -> "created_at DESC";
      case PRICE_ASC -> "member_price ASC";
      case PRICE_DESC -> "member_price DESC";
      case SAVING_DESC -> "price_amount-member_price DESC";
      case DISCOUNT_PERCENT_DESC -> PERCENT_KEY + " DESC,price_amount-member_price DESC";
      // What the member earns: the partner's points or the tier minimum, whichever is more.
      case POINTS_DESC -> "effective_points DESC";
      case NAME -> "name ASC";
      case RECOMMENDED, RANDOM -> throw new IllegalArgumentException(q.sort() + " is ranked by the service: searchKeys");
    };
    var args = matching.args();
    // With a text: name starts with it, name contains it, description-only matches, then the store's name only.
    String textFirst = "";
    if (!q.text().isEmpty()) { textFirst = TEXT_RANK + ","; args.addAll(rankArgs(q.text())); }
    args.add(q.limit()); args.add(q.offset());
    String sql = matching.with() + " SELECT " + PRODUCT_COLUMNS + ",member_price,COUNT(*) OVER()" + matching.from()
        + " ORDER BY " + textFirst + order + ",id LIMIT ? OFFSET ?";
    long[] total = {0};
    var hits = jdbc.query(sql, (r, i) -> {
      total[0] = r.getLong(21);
      return new SearchHit(PRODUCT.mapRow(r, i), r.getLong(20));
    }, args.toArray());
    return new SearchPage(total[0], hits);
  }

  /**
   * Every product {@link #search} would find for the same filters, reduced to what the recommended and random
   * orders need, in no particular order: the service ranks them ({@link RecommendedProducts},
   * {@link com.jovx.api.catalog.model.RandomProducts}) and reads its page
   * with {@link #hits}. The query's sort, offset and limit are not used.
   */
  public List<RecommendedProducts.Item> searchKeys(List<UUID> stores, List<java.math.BigDecimal> minimums,
      List<Integer> pointsPercents, ProductSearch q, Collection<UUID> storesMatchingText) {
    var matching = matching(stores, minimums, pointsPercents, q, storesMatchingText);
    return jdbc.query(matching.with() + " SELECT id,partner_id,category_id,created_at" + matching.from(),
        (r, i) -> new RecommendedProducts.Item(uuid(r, 1), uuid(r, 2), uuid(r, 3), r.getTimestamp(4).toInstant()),
        matching.args().toArray());
  }

  /**
   * For everything {@link #searchKeys} finds with the same filters: 0 when the product's own name starts with the
   * text, 1 when its name contains it elsewhere, 2 when only its description does, 3 when only its store's name
   * does. Empty without a text. The service puts
   * the groups in that order in the recommended and random orders, as {@link #search} does for the other orders.
   */
  public Map<UUID, Integer> textRanks(List<UUID> stores, List<java.math.BigDecimal> minimums,
      List<Integer> pointsPercents, ProductSearch q, Collection<UUID> storesMatchingText) {
    if (q.text().isEmpty()) return Map.of();
    var matching = matching(stores, minimums, pointsPercents, q, storesMatchingText);
    var args = matching.args();
    // The rank is in the select list, so its three patterns come right after the three of the WITH clause.
    args.addAll(3, rankArgs(q.text()));
    var ranks = new HashMap<UUID, Integer>();
    jdbc.query(matching.with() + " SELECT id," + TEXT_RANK + matching.from(),
        (r, i) -> { ranks.put(uuid(r, 1), r.getInt(2)); return null; }, args.toArray());
    return ranks;
  }

  /**
   * Every visible product of one category in the given stores, reduced to what a partner section needs (the product,
   * its partner and store and its date), in no particular order. The service builds the
   * sections ({@link ProductsByPartner}) and reads the shown products with {@link #hits}.
   */
  public List<ProductsByPartner.Entry> categoryEntries(List<UUID> stores, List<java.math.BigDecimal> minimums,
      List<Integer> pointsPercents, UUID categoryId) {
    var q = new ProductSearch("", categoryId, null, null, null, null, null, ProductSort.NEWEST, 0, 1);
    var matching = matching(stores, minimums, pointsPercents, q, List.of());
    return jdbc.query(matching.with() + " SELECT id,partner_id,store_id,created_at" + matching.from(),
        (r, i) -> new ProductsByPartner.Entry(uuid(r, 1), uuid(r, 2), uuid(r, 3), r.getTimestamp(4).toInstant()),
        matching.args().toArray());
  }

  /**
   * The visible products among the given ids with their member price, in no particular order. A product
   * that stopped being visible (sold out included), or whose store is not listed, is left out.
   */
  public List<SearchHit> hits(List<UUID> stores, List<java.math.BigDecimal> minimums, Collection<UUID> products) {
    if (products.isEmpty()) return List.of();
    return jdbc.query("WITH s(store_id,minimum) AS (SELECT * FROM unnest(?::text[],?::numeric[]))"
            + " SELECT " + PRODUCT_COLUMNS + ",member_price FROM (SELECT p.*,"
            + " COALESCE(p.member_price_amount,round(p.price_amount*(100-s.minimum)/100)::bigint) AS member_price"
            + " FROM products p JOIN s ON s.store_id=p.store_id::text"
            + " WHERE p.deleted_at IS NULL AND p.review_status='APPROVED' AND p.published"
            + " AND NOT (p.stock_tracked AND COALESCE(p.stock,0)=0) AND p.id::text = ANY(?)) x",
        (r, i) -> new SearchHit(PRODUCT.mapRow(r, i), r.getLong(20)),
        stores.stream().map(UUID::toString).toArray(String[]::new), minimums.toArray(java.math.BigDecimal[]::new),
        products.stream().map(UUID::toString).toArray(String[]::new));
  }

  private static String like(String text) {
    return "%" + escape(text) + "%";
  }

  private static String escape(String text) {
    return text.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
  }

  /** The three patterns of {@link #TEXT_RANK}: name prefix, name contains, description contains. */
  private static List<Object> rankArgs(String text) {
    return List.of(escape(text) + "%", like(text), like(text));
  }

  /** The stores, the computed columns and the filters of a public search; the caller adds what it selects. */
  private record Matching(String with, String from, List<Object> args) {}

  private static Matching matching(List<UUID> stores, List<java.math.BigDecimal> minimums,
      List<Integer> pointsPercents, ProductSearch q, Collection<UUID> storesMatchingText) {
    var args = new ArrayList<Object>();
    args.add(stores.stream().map(UUID::toString).toArray(String[]::new));
    args.add(minimums.toArray(java.math.BigDecimal[]::new));
    args.add(pointsPercents.toArray(Integer[]::new));
    // A product out of stock is not shown to members and visitors anywhere (owner decision 2026-12-19): it is out of
    // every list, total and page, and is back when it is back in stock. Untracked stock counts as in stock.
    var where = new StringBuilder(" WHERE p.deleted_at IS NULL AND p.review_status='APPROVED' AND p.published"
        + " AND NOT (p.stock_tracked AND COALESCE(p.stock,0)=0)");
    if (q.categoryId() != null) { where.append(" AND p.category_id=?"); args.add(q.categoryId().toString()); }
    if (q.favouritesOf() != null) {
      where.append(" AND EXISTS (SELECT 1 FROM product_favourites f WHERE f.account_id=? AND f.product_id=p.id)");
      args.add(q.favouritesOf().toString());
    }
    if (!q.text().isEmpty()) {
      String like = like(q.text());
      where.append(" AND (jovx_ar_norm(p.name) LIKE ? OR jovx_ar_norm(p.description) LIKE ?");
      args.add(like); args.add(like);
      if (!storesMatchingText.isEmpty()) {
        where.append(" OR p.store_id::text = ANY(?)");
        args.add(storesMatchingText.stream().map(UUID::toString).toArray(String[]::new));
      }
      where.append(")");
    }
    var outer = new StringBuilder(" WHERE TRUE");
    if (q.minPrice() != null) { outer.append(" AND member_price>=?"); args.add(q.minPrice()); }
    if (q.maxPrice() != null) { outer.append(" AND member_price<=?"); args.add(q.maxPrice()); }
    return new Matching(
        "WITH s(store_id,minimum,points_percent) AS (SELECT * FROM unnest(?::text[],?::numeric[],?::int[]))",
        " FROM (SELECT p.*,"
            + " COALESCE(p.member_price_amount,round(p.price_amount*(100-s.minimum)/100)::bigint) AS member_price,"
            + " GREATEST(p.points,round(p.price_amount::numeric*s.points_percent/100)::bigint) AS effective_points"
            + " FROM products p JOIN s ON s.store_id=p.store_id::text" + where + ") x" + outer, args);
  }

  /**
   * Stores with a visible product (approved, published, not deleted, not out of stock) whose normalized
   * name contains the already normalized text. The store's own status is the caller's business.
   */
  public Set<UUID> storesSellingName(String normalizedText) {
    String like = "%" + normalizedText.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
    return new HashSet<>(jdbc.query(
        "SELECT DISTINCT p.store_id FROM products p WHERE p.deleted_at IS NULL AND p.review_status='APPROVED'"
            + " AND p.published AND NOT (p.stock_tracked AND COALESCE(p.stock,0)=0)"
            + " AND jovx_ar_norm(p.name) LIKE ?",
        (r, i) -> UUID.fromString(r.getString(1).strip()), like));
  }

  /**
   * Candidates of the Home "Biggest discounts" list: among the visible, in-stock products of the listed
   * stores whose exact discount percent reaches the floor, the best one per partner, category and city
   * (higher percent, then larger saving, then id). A product without stock tracking counts as in stock.
   */
  public List<TopOffer> topOffers(List<UUID> stores, List<java.math.BigDecimal> minimums, List<UUID> cities,
      java.math.BigDecimal floorPercent) {
    String sql = "WITH s(store_id,minimum,city_id) AS (SELECT * FROM unnest(?::text[],?::numeric[],?::text[]))"
        + " SELECT DISTINCT ON (partner_id,category_id,city_id) " + PRODUCT_COLUMNS + ",member_price,city_id"
        + " FROM (SELECT p.*,s.city_id,"
        + " COALESCE(p.member_price_amount,round(p.price_amount*(100-s.minimum)/100)::bigint) AS member_price"
        + " FROM products p JOIN s ON s.store_id=p.store_id::text"
        + " WHERE p.deleted_at IS NULL AND p.review_status='APPROVED' AND p.published"
        + " AND " + Rules.NOT_SOLD_OUT_SQL + ") x"
        + " WHERE (price_amount-member_price)*100>=?::numeric*price_amount"
        + " ORDER BY partner_id,category_id,city_id," + PERCENT_KEY + " DESC,price_amount-member_price DESC,id";
    return jdbc.query(sql, (r, i) -> new TopOffer(PRODUCT.mapRow(r, i), r.getLong(20), uuid(r, 21)),
        stores.stream().map(UUID::toString).toArray(String[]::new), minimums.toArray(java.math.BigDecimal[]::new),
        cities.stream().map(UUID::toString).toArray(String[]::new), floorPercent);
  }

  public List<Product> reviewQueue(ReviewStatus status, int limit) {
    return jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM products WHERE deleted_at IS NULL"
        + (status == null ? "" : " AND review_status=?") + " ORDER BY updated_at LIMIT ?",
        PRODUCT, status == null ? new Object[] {limit} : new Object[] {status.name(), limit});
  }

  /** Writes the partner's edit; the version check is done by the caller under the row lock. */
  public void updateDetails(UUID id, ProductDraft d, ReviewStatus status, String reason, Instant now) {
    jdbc.update("UPDATE products SET category_id=?,name=?,description=?,price_amount=?,member_price_amount=?,points=?,"
            + "stock_tracked=?,stock=?,review_status=?,review_reason=?,version=version+1,updated_at=? WHERE id=?",
        d.categoryId().toString(), d.name(), d.description(), d.priceAmount(), d.memberPriceAmount(), d.points(),
        d.stockTracked(), d.stock(), status.name(), reason, ts(now), id.toString());
  }

  public void updateStock(UUID id, Integer stock, Instant now) {
    jdbc.update("UPDATE products SET stock=?,version=version+1,updated_at=? WHERE id=?", stock, ts(now), id.toString());
  }

  public void updatePublished(UUID id, boolean published, Instant now) {
    jdbc.update("UPDATE products SET published=?,version=version+1,updated_at=? WHERE id=?", published, ts(now), id.toString());
  }

  public void review(UUID id, ReviewStatus status, String reason, UUID actor, Instant now) {
    jdbc.update("UPDATE products SET review_status=?,review_reason=?,reviewed_by=?,reviewed_at=?,version=version+1 WHERE id=?",
        status.name(), reason, actor.toString(), ts(now), id.toString());
  }

  /** Images count as product data (decision 24): any change returns the product to review. */
  public void backToReview(UUID id, Instant now) {
    jdbc.update("UPDATE products SET review_status='PENDING',review_reason=NULL,version=version+1,updated_at=? WHERE id=?",
        ts(now), id.toString());
  }

  public void softDelete(UUID id, Instant now) {
    jdbc.update("UPDATE products SET deleted_at=?,updated_at=? WHERE id=?", ts(now), ts(now), id.toString());
  }

  // ---- favourites ----

  /** Marks the product for the account; marking it again changes nothing. */
  public void addFavourite(UUID account, UUID product, Instant now) {
    jdbc.update("INSERT INTO product_favourites(account_id,product_id,created_at) VALUES (?,?,?) ON CONFLICT DO NOTHING",
        account.toString(), product.toString(), ts(now));
  }

  /** Removes the mark; a product that is not marked, or does not exist, changes nothing. */
  public void removeFavourite(UUID account, UUID product) {
    jdbc.update("DELETE FROM product_favourites WHERE account_id=? AND product_id=?", account.toString(), product.toString());
  }

  /** Which of the given products the account marked. */
  public Set<UUID> favourites(UUID account, Collection<UUID> products) {
    if (products.isEmpty()) return Set.of();
    return new HashSet<>(jdbc.query(
        "SELECT product_id FROM product_favourites WHERE account_id=? AND product_id::text = ANY(?)",
        (r, i) -> uuid(r, 1), account.toString(), products.stream().map(UUID::toString).toArray(String[]::new)));
  }

  /** Every mark of the account, when the account is deleted or closed. */
  public void eraseFavourites(UUID account) {
    jdbc.update("DELETE FROM product_favourites WHERE account_id=?", account.toString());
  }

  // ---- images ----

  public List<ProductImage> images(UUID product) {
    return jdbc.query("SELECT id,product_id,position,object_key,content_type,size_bytes FROM product_images"
        + " WHERE product_id=? ORDER BY position", IMAGE, product.toString());
  }

  public Map<UUID, List<ProductImage>> images(Collection<UUID> products) {
    var result = new HashMap<UUID, List<ProductImage>>();
    if (products.isEmpty()) return result;
    var keys = products.stream().map(UUID::toString).toList();
    String marks = String.join(",", Collections.nCopies(keys.size(), "?"));
    for (var i : jdbc.query("SELECT id,product_id,position,object_key,content_type,size_bytes FROM product_images"
        + " WHERE product_id IN (" + marks + ") ORDER BY position", IMAGE, keys.toArray()))
      result.computeIfAbsent(i.productId(), k -> new ArrayList<>()).add(i);
    return result;
  }

  public void insertImage(ProductImage i, Instant now) {
    jdbc.update("INSERT INTO product_images(id,product_id,position,object_key,content_type,size_bytes,created_at) VALUES (?,?,?,?,?,?,?)",
        i.id().toString(), i.productId().toString(), i.position(), i.objectKey(), i.contentType(), i.sizeBytes(), ts(now));
  }

  /** Removes one image and closes the gap so position 0 stays the cover. */
  public Optional<ProductImage> deleteImage(UUID product, UUID image) {
    var found = first(jdbc.query("SELECT id,product_id,position,object_key,content_type,size_bytes FROM product_images"
        + " WHERE id=? AND product_id=?", IMAGE, image.toString(), product.toString()));
    found.ifPresent(i -> {
      jdbc.update("DELETE FROM product_images WHERE id=?", i.id().toString());
      for (var later : images(product))
        if (later.position() > i.position())
          jdbc.update("UPDATE product_images SET position=? WHERE id=?", later.position() - 1, later.id().toString());
    });
    return found;
  }

  public void event(UUID product, UUID actor, String action, String reason, Instant now) {
    jdbc.update("INSERT INTO product_events(id,product_id,actor_id,action,reason,created_at) VALUES (?,?,?,?,?,?)",
        UUID.randomUUID().toString(), product.toString(), actor.toString(), action, reason, ts(now));
  }

  // ---- mapping ----

  private static final RowMapper<Category> CATEGORY = (r, i) -> new Category(uuid(r, 1), r.getString(2), r.getInt(3), r.getBoolean(4));
  private static final RowMapper<ProductImage> IMAGE = (r, i) -> new ProductImage(uuid(r, 1), uuid(r, 2), r.getInt(3),
      r.getString(4), r.getString(5), r.getInt(6));
  private static final RowMapper<Product> PRODUCT = (r, i) -> new Product(uuid(r, 1), uuid(r, 2), uuid(r, 3), uuid(r, 4),
      uuid(r, 5), r.getString(6), r.getString(7), r.getLong(8), r.getString(9),
      r.getObject(10) == null ? null : r.getLong(10), r.getLong(11), r.getBoolean(12),
      r.getObject(13) == null ? null : r.getInt(13), ReviewStatus.valueOf(r.getString(14)), r.getString(15),
      r.getBoolean(16), r.getInt(17), r.getTimestamp(18).toInstant(), r.getTimestamp(19).toInstant());

  private static UUID uuid(ResultSet r, int i) throws SQLException {
    String v = r.getString(i);
    return v == null ? null : UUID.fromString(v.strip());
  }

  private static Timestamp ts(Instant v) {
    return v == null ? null : Timestamp.from(v);
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
