package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.dto.CatalogDtos.PublicProductView;
import com.jovx.api.catalog.model.CatalogModels.Product;
import com.jovx.api.catalog.model.CatalogModels.ProductSearch;
import com.jovx.api.catalog.model.CatalogModels.ReviewStatus;
import com.jovx.api.catalog.model.CatalogModels.SearchHit;
import com.jovx.api.catalog.model.CatalogModels.SearchPage;
import com.jovx.api.catalog.model.RecommendedProducts.Item;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

/** Product favourites of a signed-in account, and the Store list that shows them. */
class MemberProductServiceTest {
  static final Instant NOW = Instant.parse("2026-12-07T10:00:00Z");
  static final UUID CITY = new UUID(0, 1), STORE = new UUID(0, 2), PARTNER = new UUID(0, 3), CATEGORY = new UUID(0, 4);
  static final UUID MEMBER = new UUID(1, 1), SESSION = new UUID(1, 2);

  private final CatalogRepository repository = mock(CatalogRepository.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final CatalogService catalog = new CatalogService(repository, partners, mock(ActorAccess.class),
      mock(ImageStore.class), mock(ImageProcessor.class), tx, clock, mock(TopDiscountCache.class));
  private final MemberProductService service = new MemberProductService(catalog, repository, partners, actors, tx, clock);

  static UUID product(int n) {
    return new UUID(9, n);
  }

  static Product product(int n, ReviewStatus status, boolean published) {
    return new Product(product(n), new UUID(8, n), STORE, PARTNER, CATEGORY, "منتج " + n, null, 1000, "SYP", null, 20,
        false, null, status, null, published, 0, NOW, NOW);
  }

  static SearchHit hit(int n) {
    return new SearchHit(product(n, ReviewStatus.APPROVED, true), 900);
  }

  private void theStoreIsListed() {
    when(partners.listedStores()).thenReturn(List.of(new ListedStore(STORE, PARTNER, "متجر", CITY, "دمشق",
        new BigDecimal("10"), PartnerTier.REGULAR)));
  }

  /** The query of the latest list read. */
  private ProductSearch searched() {
    var query = ArgumentCaptor.forClass(ProductSearch.class);
    verify(repository, atLeastOnce()).search(anyList(), anyList(), anyList(), query.capture(), anyCollection());
    return query.getValue();
  }

  @Test
  void theMemberListTellsEachFavouriteAndTheGuestListLeavesTheFlagOut() {
    theStoreIsListed();
    when(repository.search(anyList(), anyList(), anyList(), any(), anyCollection()))
        .thenReturn(new SearchPage(2, List.of(hit(1), hit(2))));
    when(repository.favourites(MEMBER, List.of(product(1), product(2)))).thenReturn(Set.of(product(2)));

    var mine = service.search(MEMBER, SESSION, "MEMBER", null, null, null, null, null, null, null, null, "PRICE_ASC", null, 0, 20);

    verify(actors).requireRole(MEMBER, SESSION, "MEMBER");
    assertEquals(2, mine.total());
    assertEquals(Arrays.asList(false, true), mine.items().stream().map(PublicProductView::favourite).toList());
    assertNull(searched().favouritesOf(), "without favouritesOnly the list is the whole Store");

    var guest = catalog.publicSearch(null, null, null, null, null, null, null, "PRICE_ASC", null, 0, 20);

    assertEquals(Arrays.asList(null, null), guest.items().stream().map(PublicProductView::favourite).toList());
    verify(repository, times(1)).favourites(any(), anyCollection());
  }

  @Test
  void theRandomOrderOfTheMemberListKeepsTheFavouritesAndTheSeedRules() {
    theStoreIsListed();
    var ranked = List.of(new com.jovx.api.partners.api.PartnerLookup.RankedPartner(PARTNER, PartnerTier.GOLD, true));
    when(partners.dailyOrder(null)).thenReturn(ranked);
    var keys = List.of(new Item(product(1), PARTNER, CATEGORY, NOW, false), new Item(product(2), PARTNER, CATEGORY, NOW, false),
        new Item(product(3), PARTNER, CATEGORY, NOW, true));
    when(repository.searchKeys(anyList(), anyList(), anyList(), any(), anyCollection())).thenReturn(keys);
    when(repository.hits(anyList(), anyList(), anyCollection())).thenReturn(List.of(hit(1), hit(2), hit(3)));
    when(repository.favourites(eq(MEMBER), anyCollection())).thenReturn(Set.of(product(2)));

    var random = service.search(MEMBER, SESSION, "MEMBER", true, null, null, null, null, null, null, null, "RANDOM",
        "31", 0, 20);

    var ranking = ArgumentCaptor.forClass(ProductSearch.class);
    verify(repository).searchKeys(anyList(), anyList(), anyList(), ranking.capture(), anyCollection());
    assertEquals(MEMBER, ranking.getValue().favouritesOf(), "the random order ranks the favourites only");
    assertEquals(3, random.total());
    assertEquals(List.of(product(1), product(2), product(3)), random.items().stream().map(PublicProductView::id).toList(),
        "the gold partner's two products in stock take the places, the sold out one is last");
    assertEquals(Arrays.asList(false, true, false), random.items().stream().map(PublicProductView::favourite).toList());
    for (String seed : new String[] {null, "-3", "2147483648"})
      assertEquals("INVALID_QUERY", assertThrows(DomainException.class, () -> service.search(MEMBER, SESSION, "MEMBER",
          true, null, null, null, null, null, null, null, "RANDOM", seed, 0, 20)).code(), "seed " + seed);
  }

  @Test
  void favouritesOnlyNarrowsTheListForEveryOrderTheRecommendedOneIncluded() {
    theStoreIsListed();
    when(repository.search(anyList(), anyList(), anyList(), any(), anyCollection()))
        .thenReturn(new SearchPage(1, List.of(hit(1))));
    when(repository.favourites(MEMBER, List.of(product(1)))).thenReturn(Set.of(product(1)));

    var named = service.search(MEMBER, SESSION, "FAMILY_MEMBER", true, "قهوة", CATEGORY, null, null, null, null, true,
        "NAME", null, 0, 20);

    verify(actors).requireRole(MEMBER, SESSION, "FAMILY_MEMBER");
    var query = searched();
    assertEquals(MEMBER, query.favouritesOf());
    assertEquals("قهوه", query.text(), "the other filters still apply");
    assertEquals(CATEGORY, query.categoryId());
    assertTrue(query.inStockOnly());
    assertEquals(List.of(true), named.items().stream().map(PublicProductView::favourite).toList());

    when(repository.searchKeys(anyList(), anyList(), anyList(), any(), anyCollection()))
        .thenReturn(List.of(new Item(product(1), PARTNER, CATEGORY, NOW, false)));
    when(repository.hits(anyList(), anyList(), anyCollection())).thenReturn(List.of(hit(1)));

    var recommended = service.search(MEMBER, SESSION, "MEMBER", true, null, null, null, null, null, null, null,
        "RECOMMENDED", null, 0, 20);

    var ranked = ArgumentCaptor.forClass(ProductSearch.class);
    verify(repository).searchKeys(anyList(), anyList(), anyList(), ranked.capture(), anyCollection());
    assertEquals(MEMBER, ranked.getValue().favouritesOf(), "the day's order ranks the favourites only");
    assertEquals(1, recommended.total());
    assertEquals(List.of(product(1)), recommended.items().stream().map(PublicProductView::id).toList());
    assertEquals("INVALID_QUERY", assertThrows(DomainException.class, () -> service.search(MEMBER, SESSION, "MEMBER",
        true, null, null, null, null, null, null, null, "CHEAPEST", null, 0, 20)).code());
  }

  @Test
  void aProductMembersCanSeeBecomesAFavouriteAndMarkingItAgainIsTheSameWrite() {
    theStoreIsListed();
    when(repository.product(product(1))).thenReturn(Optional.of(product(1, ReviewStatus.APPROVED, true)));

    service.add(MEMBER, SESSION, "MEMBER", product(1));
    service.add(MEMBER, SESSION, "MEMBER", product(1));

    var order = inOrder(actors, repository);
    order.verify(actors).requireRole(MEMBER, SESSION, "MEMBER");
    order.verify(repository).addFavourite(MEMBER, product(1), NOW);
    verify(repository, times(2)).addFavourite(MEMBER, product(1), NOW);
  }

  @Test
  void aProductMembersCannotSeeIsNotFoundAndNothingIsWritten() {
    theStoreIsListed();
    when(repository.product(product(1))).thenReturn(Optional.of(product(1, ReviewStatus.PENDING, true)));
    when(repository.product(product(2))).thenReturn(Optional.of(product(2, ReviewStatus.HIDDEN, true)));
    when(repository.product(product(3))).thenReturn(Optional.of(product(3, ReviewStatus.APPROVED, false)));
    // Deleted and unknown products are not returned by the repository at all.
    when(repository.product(product(4))).thenReturn(Optional.empty());

    for (int n = 1; n <= 4; n++) {
      UUID id = product(n);
      var refused = assertThrows(DomainException.class, () -> service.add(MEMBER, SESSION, "MEMBER", id));
      assertEquals(Kind.NOT_FOUND, refused.kind());
      assertEquals("PRODUCT_NOT_FOUND", refused.code());
    }

    // An approved, shown product whose store or partner is not active is not listed either.
    when(partners.listedStores()).thenReturn(List.of());
    when(repository.product(product(5))).thenReturn(Optional.of(product(5, ReviewStatus.APPROVED, true)));
    assertEquals("PRODUCT_NOT_FOUND",
        assertThrows(DomainException.class, () -> service.add(MEMBER, SESSION, "MEMBER", product(5))).code());
    verify(repository, never()).addFavourite(any(), any(), any());
  }

  @Test
  void aFavouriteCanAlwaysBeDroppedWhateverBecameOfTheProduct() {
    service.remove(MEMBER, SESSION, "FAMILY_MEMBER", product(4));

    var order = inOrder(actors, repository);
    order.verify(actors).requireRole(MEMBER, SESSION, "FAMILY_MEMBER");
    order.verify(repository).removeFavourite(MEMBER, product(4));
    verify(repository, never()).product(any());
    verifyNoInteractions(partners);
  }

  @Test
  void onlyMemberAndFamilyAccountsWithALiveSessionHaveFavourites() {
    for (String role : Arrays.asList("PARTNER", "ADMIN", "PARTNER_EMPLOYEE", null)) {
      for (Runnable call : calls(role)) {
        var refused = assertThrows(DomainException.class, call::run);
        assertEquals(Kind.FORBIDDEN, refused.kind(), String.valueOf(role));
      }
    }
    verifyNoInteractions(actors, repository, partners);

    // The role of the token is checked against the stored account and its session before anything is read.
    doThrow(new DomainException(Kind.FORBIDDEN, "ACCESS_REVOKED")).when(actors).requireRole(MEMBER, SESSION, "MEMBER");
    for (Runnable call : calls("MEMBER"))
      assertEquals("ACCESS_REVOKED", assertThrows(DomainException.class, call::run).code());
    verifyNoInteractions(repository, partners);
  }

  private List<Runnable> calls(String role) {
    return List.of(
        () -> service.search(MEMBER, SESSION, role, true, null, null, null, null, null, null, null, null, null, null, null),
        () -> service.add(MEMBER, SESSION, role, product(1)),
        () -> service.remove(MEMBER, SESSION, role, product(1)));
  }

  @Test
  void erasingAnAccountsFavouritesJoinsTheCallersTransaction() {
    var erasure = new ProductFavouriteErasureService(repository);
    assertThrows(IllegalStateException.class, () -> erasure.eraseAccount(MEMBER));
    verifyNoInteractions(repository);

    TransactionSynchronizationManager.setActualTransactionActive(true);
    try {
      erasure.eraseAccount(MEMBER);
    } finally {
      TransactionSynchronizationManager.setActualTransactionActive(false);
    }
    verify(repository).eraseFavourites(MEMBER);
  }
}
