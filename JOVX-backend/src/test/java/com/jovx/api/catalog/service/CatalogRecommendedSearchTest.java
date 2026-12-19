package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.dto.CatalogDtos.PublicProductView;
import com.jovx.api.catalog.model.CatalogModels.Product;
import com.jovx.api.catalog.model.CatalogModels.ReviewStatus;
import com.jovx.api.catalog.model.CatalogModels.SearchHit;
import com.jovx.api.catalog.model.RecommendedProducts;
import com.jovx.api.catalog.model.RecommendedProducts.Item;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.api.PartnerTime;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** sort=RECOMMENDED: the service ranks the whole filtered list for today and reads only the asked page. */
class CatalogRecommendedSearchTest {
  static final Instant NOW = Instant.parse("2026-12-07T10:00:00Z");
  static final UUID CITY = new UUID(0, 1), STORE = new UUID(0, 2), PARTNER = new UUID(0, 3), CATEGORY = new UUID(0, 4);

  private final CatalogRepository repository = mock(CatalogRepository.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final CatalogService service = new CatalogService(repository, partners, mock(ActorAccess.class),
      mock(ImageStore.class), mock(ImageProcessor.class),
      new TransactionTemplate(mock(PlatformTransactionManager.class)), clock, mock(TopDiscountCache.class));

  static UUID product(int n) {
    return new UUID(9, n);
  }

  static SearchHit hit(int n) {
    return new SearchHit(new Product(product(n), new UUID(8, n), STORE, PARTNER, CATEGORY, "منتج " + n, null, 1000,
        "SYP", null, 20, false, null, ReviewStatus.APPROVED, null, true, 0, NOW.minusSeconds(n), NOW.minusSeconds(n)), 900);
  }

  @Test
  void theAskedPageOfTodaysRankingComesBackInItsOrderAndAHiddenProductIsSkipped() {
    when(partners.listedStores()).thenReturn(List.of(new ListedStore(STORE, PARTNER, "متجر", CITY, "دمشق",
        new BigDecimal("10"), PartnerTier.GOLD)));
    var ranked = List.of(new RankedPartner(PARTNER, PartnerTier.GOLD, true));
    when(partners.dailyOrder(CITY)).thenReturn(ranked);
    var items = new ArrayList<Item>();
    for (int n = 1; n <= 5; n++) items.add(new Item(product(n), PARTNER, CATEGORY, NOW.minusSeconds(n), false));
    when(repository.searchKeys(anyList(), anyList(), anyList(), any(), anyCollection())).thenReturn(items);
    var expected = RecommendedProducts.order(items, ranked, PartnerTime.today(clock).toEpochDay());
    var asked = new ArrayList<Collection<UUID>>();
    when(repository.hits(anyList(), anyList(), anyCollection())).thenAnswer(call -> {
      Collection<UUID> ids = call.getArgument(2);
      asked.add(List.copyOf(ids));
      // The database answers in its own order, and the second product of the page was hidden a moment ago.
      var found = new ArrayList<SearchHit>();
      for (var id : ids) if (!id.equals(expected.get(2))) found.add(hit((int) id.getLeastSignificantBits()));
      Collections.reverse(found);
      return found;
    });

    var page = service.publicSearch(null, null, CITY, null, null, null, null, "RECOMMENDED", null, 1, 3);

    assertEquals(List.of(expected.subList(1, 4)), asked, "only the asked page is read in full");
    assertEquals(5, page.total(), "the total counts the whole ranking");
    assertEquals(1, page.offset());
    assertEquals(3, page.limit());
    assertEquals(List.of(expected.get(1), expected.get(3)), page.items().stream().map(PublicProductView::id).toList());
    assertEquals(900, page.items().getFirst().memberPriceAmount());
    assertEquals(80, page.items().getFirst().points(), "the gold tier's 8% of 1,000");
    verify(repository, never()).search(any(), any(), any(), any(), any());
  }

  @Test
  void aPageBeyondTheEndIsEmptyAndTheLimitsOfTheOtherOrdersApply() {
    when(partners.listedStores()).thenReturn(List.of(new ListedStore(STORE, PARTNER, "متجر", CITY, "دمشق",
        new BigDecimal("10"), PartnerTier.REGULAR)));
    when(repository.searchKeys(anyList(), anyList(), anyList(), any(), anyCollection()))
        .thenReturn(List.of(new Item(product(1), PARTNER, CATEGORY, NOW, false)));

    var page = service.publicSearch(null, null, null, null, null, null, null, "RECOMMENDED", null, 20, null);

    assertEquals(1, page.total());
    assertTrue(page.items().isEmpty());
    verify(partners).dailyOrder(null);
    assertEquals("INVALID_QUERY", assertThrows(DomainException.class,
        () -> service.publicSearch(null, null, null, null, null, null, null, "RECOMMENDED", null, 0, 51)).code());
    assertEquals("INVALID_QUERY", assertThrows(DomainException.class,
        () -> service.publicSearch(null, null, null, null, null, null, null, "recommended", null, 0, 20)).code());
  }

  @Test
  void withATextTheProductsMatchingByNameComeFirstInTheRankedOrderAcrossPages() {
    when(partners.listedStores()).thenReturn(List.of(new ListedStore(STORE, PARTNER, "متجر", CITY, "دمشق",
        new BigDecimal("10"), PartnerTier.GOLD)));
    var ranked = List.of(new RankedPartner(PARTNER, PartnerTier.GOLD, true));
    when(partners.dailyOrder(CITY)).thenReturn(ranked);
    var items = new ArrayList<Item>();
    for (int n = 1; n <= 6; n++) items.add(new Item(product(n), PARTNER, CATEGORY, NOW.minusSeconds(n), false));
    when(repository.searchKeys(anyList(), anyList(), anyList(), any(), anyCollection())).thenReturn(items);
    var today = RecommendedProducts.order(items, ranked, PartnerTime.today(clock).toEpochDay());
    var ranks = new java.util.HashMap<UUID, Integer>();
    ranks.put(today.get(1), 0); ranks.put(today.get(4), 0);
    ranks.put(today.get(5), 2); ranks.put(today.get(3), 2);
    ranks.put(today.get(0), 1); ranks.put(today.get(2), 1);
    when(repository.textRanks(anyList(), anyList(), anyList(), any(), anyCollection())).thenReturn(ranks);
    when(repository.hits(anyList(), anyList(), anyCollection())).thenAnswer(call -> {
      var found = new ArrayList<SearchHit>();
      for (var id : (Collection<UUID>) call.getArgument(2)) found.add(hit((int) id.getLeastSignificantBits()));
      return found;
    });

    var expected = List.of(today.get(1), today.get(4), today.get(0), today.get(2), today.get(3), today.get(5));
    // name matches, then description-only matches, then store-name-only matches, each in the ranked order
    var first = service.publicSearch("منتج", null, CITY, null, null, null, null, "RECOMMENDED", null, 0, 4);
    var second = service.publicSearch("منتج", null, CITY, null, null, null, null, "RECOMMENDED", null, 4, 4);

    assertEquals(expected.subList(0, 4), first.items().stream().map(PublicProductView::id).toList());
    assertEquals(expected.subList(4, 6), second.items().stream().map(PublicProductView::id).toList());
    assertEquals(6, first.total());
  }
}
