package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.dto.CatalogDtos.PublicProductView;
import com.jovx.api.catalog.model.CatalogModels.Product;
import com.jovx.api.catalog.model.CatalogModels.ProductSearch;
import com.jovx.api.catalog.model.CatalogModels.ProductSort;
import com.jovx.api.catalog.model.CatalogModels.ReviewStatus;
import com.jovx.api.catalog.model.CatalogModels.SearchHit;
import com.jovx.api.catalog.model.CatalogModels.SearchPage;
import com.jovx.api.catalog.model.RandomProducts;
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
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** sort=RANDOM and its seed: the service ranks the whole filtered list for today and the seed, and reads the asked page. */
class CatalogRandomSearchTest {
  static final Instant NOW = Instant.parse("2026-12-15T10:00:00Z");
  static final UUID CITY = new UUID(0, 1), STORE = new UUID(0, 2), GOLD = new UUID(0, 3), REGULAR = new UUID(0, 5),
      CATEGORY = new UUID(0, 4);

  private final CatalogRepository repository = mock(CatalogRepository.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final CatalogService service = new CatalogService(repository, partners, mock(ActorAccess.class),
      mock(ImageStore.class), mock(ImageProcessor.class),
      new TransactionTemplate(mock(PlatformTransactionManager.class)), clock, mock(TopDiscountCache.class));
  private final List<RankedPartner> ranked = List.of(new RankedPartner(GOLD, PartnerTier.GOLD, true),
      new RankedPartner(REGULAR, PartnerTier.REGULAR, false));
  private final List<Item> items = new ArrayList<>();

  static UUID product(int n) {
    return new UUID(9, n);
  }

  static SearchHit hit(int n) {
    return new SearchHit(new Product(product(n), new UUID(8, n), STORE, GOLD, CATEGORY, "منتج " + n, null, 1000,
        "SYP", null, 20, false, null, ReviewStatus.APPROVED, null, true, 0, NOW.minusSeconds(n), NOW.minusSeconds(n)), 900);
  }

  /** 30 products: ten of the gold partner, twenty of a regular one. */
  private void aStoreWithThirtyProducts() {
    when(partners.listedStores()).thenReturn(List.of(new ListedStore(STORE, GOLD, "متجر", CITY, "دمشق",
        new BigDecimal("10"), PartnerTier.GOLD)));
    when(partners.dailyOrder(any())).thenReturn(ranked);
    for (int n = 1; n <= 30; n++)
      items.add(new Item(product(n), n <= 10 ? GOLD : REGULAR, CATEGORY, NOW.minusSeconds(n)));
    when(repository.searchKeys(anyList(), anyList(), anyList(), any(), anyCollection())).thenReturn(items);
    when(repository.hits(anyList(), anyList(), anyCollection())).thenAnswer(call -> {
      Collection<UUID> ids = call.getArgument(2);
      var found = new ArrayList<SearchHit>();
      for (var id : ids) found.add(hit((int) id.getLeastSignificantBits()));
      Collections.reverse(found); // the database answers in its own order
      return found;
    });
  }

  private List<UUID> ids(com.jovx.api.catalog.dto.CatalogDtos.PublicProductPage page) {
    return page.items().stream().map(PublicProductView::id).toList();
  }

  @Test
  void theAskedPageOfTodaysRandomOrderComesBackInItsOrderWithTheWholeTotal() {
    aStoreWithThirtyProducts();
    var expected = RandomProducts.order(items, ranked, 777);

    var page = service.publicSearch(null, null, CITY, null, null, null, "RANDOM", "777", 4, 9);

    assertEquals(30, page.total(), "the total counts the whole ranking");
    assertEquals(4, page.offset());
    assertEquals(9, page.limit());
    assertEquals(expected.subList(4, 13), ids(page));
    assertEquals(900, page.items().getFirst().memberPriceAmount());
    verify(partners).dailyOrder(CITY);
    verify(repository, never()).search(any(), any(), any(), any(), any());
    var asked = ArgumentCaptor.forClass(ProductSearch.class);
    verify(repository).searchKeys(anyList(), anyList(), anyList(), asked.capture(), anyCollection());
    assertEquals(ProductSort.RANDOM, asked.getValue().sort());
  }

  @Test
  void theSameSeedPagesThroughOneListAndAnotherSeedGivesAnotherOne() {
    aStoreWithThirtyProducts();
    var whole = ids(service.publicSearch(null, null, null, null, null, null, "RANDOM", "12345", 0, 50));
    assertEquals(30, whole.size());
    assertEquals(30, new HashSet<>(whole).size(), "no product twice");

    var paged = new ArrayList<UUID>();
    for (int from = 0; from < 30; from += 7)
      paged.addAll(ids(service.publicSearch(null, null, null, null, null, null, "RANDOM", "12345", from, 7)));
    assertEquals(whole, paged, "page 2 continues page 1");

    var other = ids(service.publicSearch(null, null, null, null, null, null, "RANDOM", "12346", 0, 50));
    assertNotEquals(whole, other);
    for (var list : List.of(whole, other)) {
      assertTrue(list.subList(0, 4).stream().allMatch(id -> id.getLeastSignificantBits() <= 10),
          "four gold products first");
      assertTrue(list.subList(4, 8).stream().allMatch(id -> id.getLeastSignificantBits() > 10),
          "then four regular ones");
    }
    assertNotEquals(whole.subList(0, 4), other.subList(0, 4), "the front follows the seed");
    assertNotEquals(whole.subList(8, 30), other.subList(8, 30), "the rest follows the seed");
  }

  @Test
  void withATextTheNameMatchesLeadThenDescriptionThenStoreNameEachInTheRandomOrderAcrossPages() {
    aStoreWithThirtyProducts();
    // By the tiers alone a gold product leads. Here the gold products match the text only through the description
    // (1..5) or only through the store's name (6..10); the regular ones match by name (11..20), by description
    // (21..25) or through the store's name (26..30).
    var ranks = new HashMap<UUID, Integer>();
    for (int n = 1; n <= 30; n++) ranks.put(product(n), n <= 5 ? 1 : n <= 10 ? 2 : n <= 20 ? 0 : n <= 25 ? 1 : 2);
    when(repository.textRanks(anyList(), anyList(), anyList(), any(), anyCollection())).thenReturn(ranks);
    var random = RandomProducts.order(items, ranked, 2026);
    assertNotEquals(0, ranks.get(random.getFirst()), "the fixture: without the text no name match would lead");
    var expected = new ArrayList<UUID>();
    for (int rank = 0; rank <= 2; rank++)
      for (var id : random) if (ranks.get(id) == rank) expected.add(id);

    var first = service.publicSearch("قهوة", null, null, null, null, null, "RANDOM", "2026", 0, 12);
    var second = service.publicSearch("قهوة", null, null, null, null, null, "RANDOM", "2026", 12, 50);

    assertEquals(30, first.total());
    assertEquals(expected.subList(0, 12), ids(first), "ten name matches, then the first description-only ones");
    assertEquals(expected.subList(12, 30), ids(second), "page 2 continues page 1");
    var whole = new ArrayList<>(ids(first));
    whole.addAll(ids(second));
    assertEquals(List.of(0, 1, 2), whole.stream().map(ranks::get).distinct().toList(), "name, description, store name");
    for (int rank = 0; rank <= 2; rank++) {
      int group = rank;
      assertEquals(random.stream().filter(id -> ranks.get(id) == group).toList(),
          whole.stream().filter(id -> ranks.get(id) == group).toList(), "inside a group the random order is kept");
    }
    assertTrue(whole.subList(0, 10).stream().allMatch(id -> id.getLeastSignificantBits() > 10),
        "the regular partner's name matches come before every gold product");
    var asked = ArgumentCaptor.forClass(ProductSearch.class);
    verify(repository, times(2)).textRanks(anyList(), anyList(), anyList(), asked.capture(), anyCollection());
    assertEquals("قهوه", asked.getValue().text(), "the normalized text reaches the ranks");
    assertNotEquals(expected, service.publicSearch("قهوة", null, null, null, null, null, "RANDOM", "2027", 0, 50)
        .items().stream().map(PublicProductView::id).toList(), "another seed reorders inside the groups");
  }

  @Test
  void aPageBeyondTheEndIsEmptyAndTheLimitsOfTheOtherOrdersApply() {
    aStoreWithThirtyProducts();

    var page = service.publicSearch(null, null, null, null, null, null, "RANDOM", "1", 30, null);

    assertEquals(30, page.total());
    assertTrue(page.items().isEmpty());
    for (int[] bad : new int[][] {{0, 51}, {0, 0}, {-1, 20}, {10_001, 20}})
      assertEquals("INVALID_QUERY", assertThrows(DomainException.class, () -> service.publicSearch(null, null, null,
          null, null, null, "RANDOM", "1", bad[0], bad[1])).code());
  }

  @Test
  void randomNeedsASeedInRange() {
    aStoreWithThirtyProducts();
    for (String seed : new String[] {null, "", " ", "abc", "-1", "+5", "1.5", "2147483648", "12345678901", "99999999999",
        "٣", "1 ", "0x10"})
      assertEquals("INVALID_QUERY", assertThrows(DomainException.class, () -> service.publicSearch(null, null, null,
          null, null, null, "RANDOM", seed, 0, 20)).code(), "seed " + seed);
    for (String seed : new String[] {"0", "7", "0000000001", "2147483647"})
      assertEquals(30, service.publicSearch(null, null, null, null, null, null, "RANDOM", seed, 0, 20).total(),
          "seed " + seed);
    verify(repository, times(4)).searchKeys(anyList(), anyList(), anyList(), any(), anyCollection());
  }

  @Test
  void aSeedWithAnotherSortIsIgnoredButStillChecked() {
    when(partners.listedStores()).thenReturn(List.of(new ListedStore(STORE, GOLD, "متجر", CITY, "دمشق",
        new BigDecimal("10"), PartnerTier.GOLD)));
    when(repository.search(anyList(), anyList(), anyList(), any(), anyCollection()))
        .thenReturn(new SearchPage(1, List.of(hit(1))));

    for (String sort : new String[] {null, "NEWEST", "NAME"})
      assertEquals(1, service.publicSearch(null, null, null, null, null, null, sort, "5", 0, 20).total());
    assertEquals(1, service.publicSearch(null, null, null, null, null, null, "NAME", null, 0, 20).total());
    for (String sort : new String[] {null, "NEWEST", "NAME", "RECOMMENDED"})
      assertEquals("INVALID_QUERY", assertThrows(DomainException.class, () -> service.publicSearch(null, null, null,
          null, null, null, sort, "2147483648", 0, 20)).code(), "sort " + sort);
    assertEquals("INVALID_QUERY", assertThrows(DomainException.class, () -> service.publicSearch(null, null, null,
        null, null, null, "NEWEST", "abc", 0, 20)).code());
    verify(repository, never()).searchKeys(any(), any(), any(), any(), any());
  }

  @Test
  void recommendedStaysWhatItWasAndIgnoresTheSeed() {
    aStoreWithThirtyProducts();
    var expected = com.jovx.api.catalog.model.RecommendedProducts.order(items, ranked,
        PartnerTime.today(clock).toEpochDay());

    var page = service.publicSearch(null, null, null, null, null, null, "RECOMMENDED", "9", 0, 50);

    assertEquals(expected, ids(page));
  }

  @Test
  void aHiddenProductIsSkippedButTheTotalStillCountsTheRanking() {
    aStoreWithThirtyProducts();
    var expected = RandomProducts.order(items, ranked, 3);
    when(repository.hits(anyList(), anyList(), anyCollection())).thenAnswer(call -> {
      Collection<UUID> ids = call.getArgument(2);
      var found = new ArrayList<SearchHit>();
      for (var id : ids) if (!id.equals(expected.get(1))) found.add(hit((int) id.getLeastSignificantBits()));
      return found;
    });

    var page = service.publicSearch(null, null, null, null, null, null, "RANDOM", "3", 0, 3);

    assertEquals(30, page.total());
    assertEquals(List.of(expected.get(0), expected.get(2)), ids(page));
  }
}
