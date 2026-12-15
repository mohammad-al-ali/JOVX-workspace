package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.dto.CatalogDtos.PartnerProductSection;
import com.jovx.api.catalog.dto.CatalogDtos.PartnerSectionPage;
import com.jovx.api.catalog.dto.CatalogDtos.PublicProductView;
import com.jovx.api.catalog.model.CatalogModels.Product;
import com.jovx.api.catalog.model.CatalogModels.ReviewStatus;
import com.jovx.api.catalog.model.CatalogModels.SearchHit;
import com.jovx.api.catalog.model.ProductsByPartner;
import com.jovx.api.catalog.model.ProductsByPartner.Entry;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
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

/** A category's products in sections, one per partner: the service builds the day's sections and reads one page. */
class CatalogProductSectionsTest {
  static final Instant NOW = Instant.parse("2026-12-15T10:00:00Z");
  static final UUID CITY = new UUID(0, 1), OTHER_CITY = new UUID(0, 9), CATEGORY = new UUID(0, 4);
  static final UUID MEMBER = new UUID(1, 1), SESSION = new UUID(1, 2);

  private final CatalogRepository repository = mock(CatalogRepository.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final CatalogService service = new CatalogService(repository, partners, mock(ActorAccess.class),
      mock(ImageStore.class), mock(ImageProcessor.class), tx, clock, mock(TopDiscountCache.class));
  private final MemberProductService member = new MemberProductService(service, repository, partners, actors, tx, clock);
  private final List<Entry> entries = new ArrayList<>();

  static UUID partner(int n) { return new UUID(1, n); }

  static UUID store(int partner) { return new UUID(2, partner); }

  static UUID product(int code) { return new UUID(9, code); }

  static ListedStore listed(int partner, PartnerTier tier, UUID city) {
    return new ListedStore(store(partner), partner(partner), "متجر " + partner, city, "مدينة", new BigDecimal("10"), tier);
  }

  static SearchHit hit(int code, int partner) {
    return new SearchHit(new Product(product(code), new UUID(8, code), store(partner), partner(partner), CATEGORY,
        "منتج " + code, null, 1000, "SYP", null, 20, false, null, ReviewStatus.APPROVED, null, true, 0,
        NOW.minusSeconds(code), NOW), 900);
  }

  /** Partners 1 (gold), 2 (silver) and 3..14 (regular) with 2, 8 and 1 products; partner 14 sells in another city. */
  private void aCategoryWithFourteenPartners() {
    var stores = new ArrayList<ListedStore>();
    var ranking = new ArrayList<RankedPartner>();
    stores.add(listed(1, PartnerTier.GOLD, CITY));
    ranking.add(new RankedPartner(partner(1), PartnerTier.GOLD, true));
    stores.add(listed(2, PartnerTier.SILVER, CITY));
    ranking.add(new RankedPartner(partner(2), PartnerTier.SILVER, false));
    for (int p = 3; p <= 14; p++) {
      stores.add(listed(p, PartnerTier.REGULAR, p == 14 ? OTHER_CITY : CITY));
      ranking.add(new RankedPartner(partner(p), PartnerTier.REGULAR, false));
    }
    when(partners.listedStores()).thenReturn(stores);
    when(partners.dailyOrder(any())).thenReturn(ranking);
    var names = new HashMap<UUID, PartnerRef>();
    for (int p = 1; p <= 14; p++)
      names.put(partner(p), new PartnerRef(partner(p), "ACTIVE", "شريك " + p, BigDecimal.TEN, PartnerTier.REGULAR, null));
    when(partners.byIds(anyCollection())).thenAnswer(call -> {
      Collection<UUID> wanted = call.getArgument(0);
      var found = new HashMap<UUID, PartnerRef>();
      for (var id : wanted) found.put(id, names.get(id));
      return found;
    });
    for (int n = 1; n <= 2; n++) entries.add(new Entry(product(100 + n), partner(1), store(1), NOW.minusSeconds(n), false));
    for (int n = 1; n <= 8; n++) entries.add(new Entry(product(200 + n), partner(2), store(2), NOW.minusSeconds(n), n == 8));
    for (int p = 3; p <= 14; p++) entries.add(new Entry(product(p * 100 + 1), partner(p), store(p), NOW, false));
    // The database only finds products of the stores it is given.
    when(repository.categoryEntries(anyList(), anyList(), anyList(), eq(CATEGORY))).thenAnswer(call -> {
      List<UUID> asked = call.getArgument(0);
      return entries.stream().filter(e -> asked.contains(e.storeId())).toList();
    });
    when(repository.categories(false)).thenReturn(List.of(new com.jovx.api.catalog.model.CatalogModels.Category(CATEGORY, "وجبات", 1, true)));
    when(repository.images(anyCollection())).thenReturn(Map.of());
    when(repository.hits(anyList(), anyList(), anyCollection())).thenAnswer(call -> {
      Collection<UUID> ids = call.getArgument(2);
      var found = new ArrayList<SearchHit>();
      for (var id : ids) {
        int code = (int) id.getLeastSignificantBits();
        found.add(hit(code, code / 100));
      }
      Collections.reverse(found);
      return found;
    });
  }

  static List<Integer> partnerNumbers(PartnerSectionPage page) {
    return page.sections().stream().map(s -> (int) s.partnerId().getLeastSignificantBits()).toList();
  }

  static List<Integer> codes(PartnerProductSection section) {
    return section.products().stream().map(p -> (int) p.id().getLeastSignificantBits()).toList();
  }

  @Test
  void theFirstPageHoldsTheGoldPartnerFirstWithItsNamesTierStoresCountAndProducts() {
    aCategoryWithFourteenPartners();

    var page = service.publicProductsByPartner(CATEGORY, null, null, null);

    assertEquals(14, page.total());
    assertEquals(0, page.offset());
    assertEquals(10, page.limit(), "ten sections by default");
    assertEquals(10, page.nextOffset());
    assertEquals(10, page.sections().size());
    var gold = page.sections().getFirst();
    assertEquals(partner(1), gold.partnerId());
    assertEquals("شريك 1", gold.partnerName());
    assertEquals("GOLD", gold.tier());
    assertEquals(List.of(store(1)), gold.storeIds());
    assertEquals(2, gold.productCount());
    assertEquals(List.of(101, 102), codes(gold), "newest first, the items of the product list");
    assertEquals(900, gold.products().getFirst().memberPriceAmount());
    assertNull(gold.products().getFirst().favourite(), "guests get no favourite flag");
    var silver = page.sections().get(1);
    assertEquals("SILVER", silver.tier());
    assertEquals(8, silver.productCount(), "the count is all the partner has in the category, 7 in stock and 1 sold out");
    assertEquals(6, silver.products().size());
    assertTrue(codes(silver).stream().allMatch(c -> c >= 201 && c <= 207), "six of the seven in stock, never the sold out 208");
    assertEquals(6, new HashSet<>(codes(silver)).size());
    verify(partners).dailyOrder(null);
    verify(repository, times(1)).categoryEntries(anyList(), anyList(), anyList(), eq(CATEGORY));
  }

  @Test
  void pagesOfSectionsFollowOneAnotherToTheEnd() {
    aCategoryWithFourteenPartners();
    var whole = service.publicProductsByPartner(CATEGORY, null, 0, 20);
    assertEquals(14, whole.sections().size());
    assertNull(whole.nextOffset(), "everything fits in one page of 20");

    var paged = new ArrayList<Integer>();
    Integer next = 0;
    int pages = 0;
    while (next != null) {
      var page = service.publicProductsByPartner(CATEGORY, null, next, 4);
      assertEquals(14, page.total());
      assertEquals(next, page.offset());
      paged.addAll(partnerNumbers(page));
      next = page.nextOffset();
      pages++;
    }
    assertEquals(4, pages);
    assertEquals(partnerNumbers(whole), paged, "page 2 continues page 1");
    assertEquals(14, new HashSet<>(paged).size());

    var beyond = service.publicProductsByPartner(CATEGORY, null, 14, 4);
    assertEquals(14, beyond.total());
    assertTrue(beyond.sections().isEmpty());
    assertNull(beyond.nextOffset());
  }

  @Test
  void theCityNarrowsTheStoresBeforeTheSectionsAreBuilt() {
    aCategoryWithFourteenPartners();

    service.publicProductsByPartner(CATEGORY, CITY, 0, 20);

    var stores = org.mockito.ArgumentCaptor.forClass(List.class);
    verify(repository).categoryEntries(stores.capture(), anyList(), anyList(), eq(CATEGORY));
    assertEquals(13, stores.getValue().size());
    assertFalse(stores.getValue().contains(store(14)), "the store of another city is not read");
    verify(partners).dailyOrder(CITY);
  }

  @Test
  void aCategoryNobodySellsInGivesNoSectionsAndReadsNoProducts() {
    aCategoryWithFourteenPartners();
    var unknown = new UUID(0, 777);
    when(repository.categoryEntries(anyList(), anyList(), anyList(), eq(unknown))).thenReturn(List.of());

    var page = service.publicProductsByPartner(unknown, null, null, null);

    assertEquals(0, page.total());
    assertTrue(page.sections().isEmpty());
    assertNull(page.nextOffset());
    verify(repository, never()).hits(any(), any(), any());
    when(partners.listedStores()).thenReturn(List.of());
    assertEquals(0, service.publicProductsByPartner(CATEGORY, null, null, null).total(), "no listed store at all");
  }

  @Test
  void aBadQueryIsInvalidQuery() {
    aCategoryWithFourteenPartners();
    for (Object[] bad : new Object[][] {{0, 0}, {0, 21}, {0, -1}, {-1, 10}, {10_001, 10}})
      assertEquals("INVALID_QUERY", assertThrows(DomainException.class, () -> service.publicProductsByPartner(CATEGORY,
          null, (Integer) bad[0], (Integer) bad[1])).code(), Arrays.toString(bad));
    assertEquals("INVALID_QUERY", assertThrows(DomainException.class,
        () -> service.publicProductsByPartner(null, null, 0, 10)).code());
    assertEquals(14, service.publicProductsByPartner(CATEGORY, null, 0, 20).sections().size(), "limit 20 is allowed");
    assertEquals(1, service.publicProductsByPartner(CATEGORY, null, 0, 1).sections().size());
    assertTrue(service.publicProductsByPartner(CATEGORY, null, 10_000, 10).sections().isEmpty(), "offset 10000 is allowed");
    verify(repository, times(3)).categoryEntries(anyList(), anyList(), anyList(), any());
  }

  @Test
  void aProductHiddenBetweenTheTwoReadsIsSkippedAndASectionLeftEmptyIsDropped() {
    aCategoryWithFourteenPartners();
    when(repository.hits(anyList(), anyList(), anyCollection())).thenAnswer(call -> {
      Collection<UUID> ids = call.getArgument(2);
      var found = new ArrayList<SearchHit>();
      for (var id : ids) {
        int code = (int) id.getLeastSignificantBits();
        if (code != 101 && code != 301) found.add(hit(code, code / 100)); // partner 3 loses its only product
      }
      return found;
    });

    var page = service.publicProductsByPartner(CATEGORY, null, 0, 20);

    assertEquals(14, page.total(), "the total still counts the ranking");
    assertEquals(13, page.sections().size());
    assertEquals(List.of(102), codes(page.sections().getFirst()));
    assertTrue(page.sections().stream().noneMatch(s -> s.partnerId().equals(partner(3))));
  }

  @Test
  void theMemberRouteTellsTheFavouritesOnEveryProductAndChecksTheRole() {
    aCategoryWithFourteenPartners();
    when(repository.favourites(eq(MEMBER), anyCollection())).thenAnswer(call -> {
      Collection<UUID> shown = call.getArgument(1);
      var marked = new HashSet<UUID>();
      for (var id : shown) if (id.getLeastSignificantBits() == 102) marked.add(id);
      return marked;
    });

    var page = member.productsByPartner(MEMBER, SESSION, "FAMILY_MEMBER", CATEGORY, null, 0, 2);

    verify(actors).requireRole(MEMBER, SESSION, "FAMILY_MEMBER");
    assertEquals(2, page.sections().size());
    assertEquals(Arrays.asList(false, true), page.sections().getFirst().products().stream().map(PublicProductView::favourite).toList());
    assertEquals(List.of(false, false, false, false, false, false),
        page.sections().get(1).products().stream().map(PublicProductView::favourite).toList());
    verify(repository, times(1)).favourites(eq(MEMBER), anyCollection());
    for (String role : new String[] {"PARTNER", "ADMIN", null})
      assertEquals("FORBIDDEN", assertThrows(DomainException.class,
          () -> member.productsByPartner(MEMBER, SESSION, role, CATEGORY, null, 0, 10)).code());
  }

  @Test
  void theSectionsAreTheSamePureRulesForTheSameDay() {
    aCategoryWithFourteenPartners();
    var expected = ProductsByPartner.sections(entries, partners.dailyOrder(null), PartnerTime.today(clock).toEpochDay());
    var page = service.publicProductsByPartner(CATEGORY, null, 0, 20);
    assertEquals(expected.stream().map(ProductsByPartner.Section::partnerId).toList(),
        page.sections().stream().map(PartnerProductSection::partnerId).toList());
    assertEquals(expected.stream().map(s -> s.products()).toList(),
        page.sections().stream().map(s -> s.products().stream().map(PublicProductView::id).toList()).toList());
  }
}
