package com.jovx.api.sales.repository;

import com.jovx.api.sales.model.CartModels.CartItem;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

/** Cart rows. Expired rows are never read; the account's next change removes them. */
@Repository
@Profile("local-postgres")
public class CartRepository {
  private static final String COLUMNS = "product_id,store_id,name,quantity,added_at,expires_at";
  private static final RowMapper<CartItem> ITEM = (r, i) -> new CartItem(
      UUID.fromString(r.getString(1)), UUID.fromString(r.getString(2)), r.getString(3), r.getInt(4),
      r.getTimestamp(5).toInstant(), r.getTimestamp(6).toInstant());
  private final JdbcTemplate jdbc;

  public CartRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  /** Serializes the changes of one account, so two quick taps cannot both pass the size limit. */
  public void lockAccount(UUID account) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", "cart:" + account);
  }

  /** The live items of one account, oldest first. */
  public List<CartItem> items(UUID account, Instant now) {
    return jdbc.query("SELECT " + COLUMNS + " FROM member_cart_items WHERE account_id=? AND expires_at>?"
        + " ORDER BY added_at,product_id", ITEM, account.toString(), ts(now));
  }

  public void removeExpired(UUID account, Instant now) {
    jdbc.update("DELETE FROM member_cart_items WHERE account_id=? AND expires_at<=?", account.toString(), ts(now));
  }

  /** Adds the product, or replaces its quantity and name; an existing row keeps the time it was first added. */
  public void put(UUID account, CartItem item) {
    jdbc.update("INSERT INTO member_cart_items(account_id," + COLUMNS + ") VALUES (?,?,?,?,?,?,?)"
            + " ON CONFLICT (account_id,product_id) DO UPDATE SET quantity=EXCLUDED.quantity,name=EXCLUDED.name",
        account.toString(), item.productId().toString(), item.storeId().toString(), item.name(), item.quantity(),
        ts(item.addedAt()), ts(item.expiresAt()));
  }

  public void extend(UUID account, UUID store, Instant expiresAt) {
    jdbc.update("UPDATE member_cart_items SET expires_at=? WHERE account_id=? AND store_id=?",
        ts(expiresAt), account.toString(), store.toString());
  }

  public void remove(UUID account, UUID product) {
    jdbc.update("DELETE FROM member_cart_items WHERE account_id=? AND product_id=?",
        account.toString(), product.toString());
  }

  public void clearStore(UUID account, UUID store) {
    jdbc.update("DELETE FROM member_cart_items WHERE account_id=? AND store_id=?",
        account.toString(), store.toString());
  }

  /** Account deletion: the holder's cart and the carts of the family accounts that used the card. */
  public void erase(UUID account) {
    jdbc.update("DELETE FROM member_cart_items WHERE account_id=? OR account_id IN"
            + " (SELECT buyer_account_id FROM sale_scans WHERE member_account_id=? AND buyer_account_id IS NOT NULL)",
        account.toString(), account.toString());
  }

  private static Timestamp ts(Instant value) {
    return Timestamp.from(value);
  }
}
