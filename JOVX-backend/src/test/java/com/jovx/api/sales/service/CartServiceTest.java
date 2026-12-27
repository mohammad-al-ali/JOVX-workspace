package com.jovx.api.sales.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.api.ProductSales;
import com.jovx.api.catalog.api.ProductSales.SellableProduct;
import com.jovx.api.common.DomainException;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerLookup.StoreRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.sales.model.CartModels.CartItem;
import com.jovx.api.sales.repository.CartRepository;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** Owner decisions 2026-12-26: a request list per account, gone a day after the last addition to a store. */
class CartServiceTest {
  private static final Instant NOW = Instant.parse("2026-12-26T09:00:00Z");
  private final CartRepository repository = mock(CartRepository.class);
  private final ProductSales products = mock(ProductSales.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final CartService carts = new CartService(repository, products, partners, mock(ActorAccess.class),
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));

  private final UUID member = UUID.randomUUID(), session = UUID.randomUUID();
  private final UUID partnerId = UUID.randomUUID(), storeId = UUID.randomUUID();

  CartServiceTest() {
    when(partners.store(storeId)).thenReturn(Optional.of(new StoreRef(storeId, partnerId, "متجر", "ACTIVE")));
    when(partners.byId(partnerId)).thenReturn(Optional.of(
        new PartnerRef(partnerId, "ACTIVE", "متجر", BigDecimal.TEN, PartnerTier.REGULAR, null)));
  }

  private UUID product(int stock, boolean shown) {
    var id = UUID.randomUUID();
    when(products.view(id)).thenReturn(Optional.of(
        new SellableProduct(id, storeId, partnerId, "قميص", 10_000, 9_000, "SYP", 200, stock, shown, null)));
    return id;
  }

  private CartItem item(UUID product, int quantity, Instant expiresAt) {
    return new CartItem(product, storeId, "قميص", quantity, NOW.minusSeconds(3600), expiresAt);
  }

  private static String code(Runnable action) {
    return assertThrows(DomainException.class, action::run).code();
  }

  @Test
  void addingAProductRestartsTheStoresDay() {
    var id = product(5, true);

    carts.put(member, session, "MEMBER", id, 2);

    var saved = ArgumentCaptor.forClass(CartItem.class);
    verify(repository).put(eq(member), saved.capture());
    assertEquals(2, saved.getValue().quantity());
    assertEquals("قميص", saved.getValue().name());
    verify(repository).extend(member, storeId, NOW.plus(Duration.ofDays(1)));
  }

  @Test
  void loweringAQuantityKeepsTheExpiry() {
    var id = product(5, true);
    var expires = NOW.plusSeconds(100);
    when(repository.items(member, NOW)).thenReturn(List.of(item(id, 3, expires)));

    carts.put(member, session, "MEMBER", id, 1);

    verify(repository, never()).extend(any(), any(), any());
  }

  @Test
  void aHiddenOrSoldOutProductCannotBeAdded() {
    var hidden = product(5, false);
    var soldOut = product(0, true);

    assertEquals("PRODUCT_NOT_AVAILABLE", code(() -> carts.put(member, session, "MEMBER", hidden, 1)));
    assertEquals("PRODUCT_NOT_AVAILABLE", code(() -> carts.put(member, session, "MEMBER", soldOut, 1)));
    verify(repository, never()).put(any(), any());
  }

  @Test
  void aProductNoLongerOfferedStaysListedAsUnavailable() {
    var id = UUID.randomUUID();
    when(products.view(id)).thenReturn(Optional.empty());
    when(repository.items(member, NOW)).thenReturn(List.of(item(id, 2, NOW.plusSeconds(100))));

    var line = carts.cart(member, session, "FAMILY_MEMBER").stores().getFirst().items().getFirst();

    assertFalse(line.available());
    assertEquals("قميص", line.name());
    assertEquals(0, line.memberPrice());
  }

  @Test
  void onlyAHouseholdAccountHasACart() {
    assertEquals("FORBIDDEN", code(() -> carts.cart(member, session, "PARTNER")));
    verifyNoInteractions(repository);
  }
}
