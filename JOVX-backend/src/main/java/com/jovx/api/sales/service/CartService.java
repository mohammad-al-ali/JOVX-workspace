package com.jovx.api.sales.service;

import static com.jovx.api.sales.model.CartModels.CART_LIFE;
import static com.jovx.api.sales.model.SalesModels.MAX_LINES;

import com.jovx.api.catalog.api.ProductSales;
import com.jovx.api.catalog.api.ProductSales.SellableProduct;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.sales.dto.CartDtos.*;
import com.jovx.api.sales.model.CartModels.CartItem;
import com.jovx.api.sales.repository.CartRepository;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The cart is a list of what a member means to buy (owner decisions 2026-12-26): it reserves nothing, each
 * account (the holder and every family account) has its own, a store's part of it lives a day after the last
 * addition, and a sale at that store empties that part.
 */
@Service
@Profile("local-postgres")
public class CartService {
  private static final Set<String> BUYERS = Set.of("MEMBER", "FAMILY_MEMBER");
  private final CartRepository repository;
  private final ProductSales products;
  private final PartnerLookup partners;
  private final ActorAccess actors;
  private final TransactionTemplate tx;
  private final Clock clock;

  public CartService(CartRepository repository, ProductSales products, PartnerLookup partners, ActorAccess actors,
      @Qualifier("salesTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.products = products; this.partners = partners; this.actors = actors;
    this.tx = tx; this.clock = clock;
  }

  public CartView cart(UUID actor, UUID sid, String role) {
    return tx.execute(s -> {
      requireBuyer(actor, sid, role);
      return view(actor, clock.instant());
    });
  }

  /** Sets the quantity of one product, adding it when it is new. Adding or raising restarts the store's day. */
  public CartView put(UUID actor, UUID sid, String role, UUID productId, int quantity) {
    return tx.execute(s -> {
      requireBuyer(actor, sid, role);
      repository.lockAccount(actor);
      Instant now = clock.instant();
      repository.removeExpired(actor, now);
      var items = repository.items(actor, now);
      var existing = items.stream().filter(x -> x.productId().equals(productId)).findFirst();
      var product = products.view(productId).orElseThrow(() -> fail(Kind.NOT_FOUND, "PRODUCT_NOT_FOUND"));
      if (!offered(product) || existing.isEmpty() && product.outOfStock())
        throw fail(Kind.CONFLICT, "PRODUCT_NOT_AVAILABLE");
      if (existing.isEmpty()
          && items.stream().filter(x -> x.storeId().equals(product.storeId())).count() >= MAX_LINES)
        throw fail(Kind.CONFLICT, "CART_FULL");
      Instant expires = existing.map(CartItem::expiresAt).orElse(now.plus(CART_LIFE));
      repository.put(actor, new CartItem(productId, product.storeId(), product.name(), quantity, now, expires));
      if (existing.isEmpty() || quantity > existing.get().quantity())
        repository.extend(actor, product.storeId(), now.plus(CART_LIFE));
      return view(actor, now);
    });
  }

  public CartView remove(UUID actor, UUID sid, String role, UUID productId) {
    return tx.execute(s -> {
      requireBuyer(actor, sid, role);
      repository.lockAccount(actor);
      Instant now = clock.instant();
      repository.removeExpired(actor, now);
      repository.remove(actor, productId);
      return view(actor, now);
    });
  }

  /** What one account asked for from one store, for the seller. Runs inside the caller's transaction. */
  List<CartLineView> forSale(UUID account, UUID storeId) {
    return repository.items(account, clock.instant()).stream()
        .filter(x -> x.storeId().equals(storeId)).map(x -> line(x, true)).toList();
  }

  /** A sale at a store empties that store's part of the buyer's cart. Runs inside the sale's transaction. */
  void clear(UUID account, UUID storeId) {
    repository.clearStore(account, storeId);
  }

  private CartView view(UUID account, Instant now) {
    var byStore = new LinkedHashMap<UUID, List<CartItem>>();
    repository.items(account, now).forEach(x -> byStore.computeIfAbsent(x.storeId(), k -> new ArrayList<>()).add(x));
    var stores = new ArrayList<CartStoreView>();
    byStore.forEach((storeId, items) -> stores.add(new CartStoreView(storeId,
        partners.store(storeId).map(PartnerLookup.StoreRef::name).orElse(""), items.getFirst().expiresAt(),
        items.stream().map(x -> line(x, false)).toList())));
    return new CartView(stores);
  }

  private CartLineView line(CartItem item, boolean seller) {
    var product = products.view(item.productId()).filter(this::offered).orElse(null);
    if (product == null)
      return new CartLineView(item.productId(), item.name(), item.quantity(), 0, 0, "SYP", 0, null, false, false, null);
    return new CartLineView(product.id(), product.name(), item.quantity(), product.priceAmount(), product.memberPrice(),
        product.currency(), product.points(), seller ? product.stock() : null, product.outOfStock(), true,
        product.coverImageUrl());
  }

  /** Shown to members and sellable now: approved and published, in an active store of an active partner. */
  private boolean offered(SellableProduct p) {
    return p.sellable() && "SYP".equals(p.currency())
        && partners.store(p.storeId()).map(PartnerLookup.StoreRef::active).orElse(false)
        && partners.byId(p.partnerId()).map(PartnerLookup.PartnerRef::active).orElse(false);
  }

  private void requireBuyer(UUID actor, UUID sid, String role) {
    if (!BUYERS.contains(role)) throw fail(Kind.FORBIDDEN, "FORBIDDEN");
    actors.requireRole(actor, sid, role);
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
