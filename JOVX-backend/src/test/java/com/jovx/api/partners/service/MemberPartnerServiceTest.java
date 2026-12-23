package com.jovx.api.partners.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.api.PartnerRatingSummaries;
import com.jovx.api.partners.api.StoreProductSearch;
import com.jovx.api.partners.dto.PartnerDtos.PublicStoreItem;
import com.jovx.api.partners.model.PartnerModels.DirectoryRow;
import com.jovx.api.partners.repository.PartnerFavouriteRepository;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.json.JsonMapper;

/** Partner favourites of a signed-in account, and the stores list that shows them. */
class MemberPartnerServiceTest {
  static final Instant NOW = Instant.parse("2026-12-14T09:00:00Z");
  static final UUID MEMBER = new UUID(1, 1), SESSION = new UUID(1, 2);
  static final UUID PARTNER_A = new UUID(5, 1), PARTNER_B = new UUID(5, 2), PARTNER_C = new UUID(5, 3);

  private final PartnerRepository directoryRows = mock(PartnerRepository.class);
  private final PartnerFavouriteRepository repository = mock(PartnerFavouriteRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final PartnerDirectoryService directory = new PartnerDirectoryService(directoryRows,
      mock(StoreProductSearch.class), mock(PartnerRatingSummaries.class), clock,
      mock(com.jovx.api.common.storage.ImageStore.class));
  private final MemberPartnerService service = new MemberPartnerService(directory, repository, actors, tx, clock);
  private final List<DirectoryRow> rows = new ArrayList<>();
  private int next = 1;

  MemberPartnerServiceTest() {
    when(directoryRows.directoryRows(any(), any(), any(), any())).thenReturn(rows);
    when(directoryRows.hoursOf(any())).thenReturn(Map.of());
    when(repository.partnersOf(MEMBER)).thenReturn(Set.of());
  }

  /** A regular store of the partner; the discount orders the stores of the DISCOUNT_DESC sort. */
  void store(String name, UUID partner, String discount) {
    rows.add(new DirectoryRow(new UUID(0, next++), partner, name, new UUID(2, 1), "مطاعم", new BigDecimal(discount),
        null, null, null, null, new UUID(3, 1), "دمشق", "المزة", null, null, null, null, null));
  }

  void threePartners() {
    store("ب 1", PARTNER_A, "5");
    store("ب 2", PARTNER_A, "5");
    store("ت", PARTNER_B, "9");
    store("ث", PARTNER_C, "7");
  }

  static List<String> names(com.jovx.api.partners.dto.PartnerDtos.PublicStorePage page) {
    return page.items().stream().map(PublicStoreItem::name).toList();
  }

  static List<Boolean> flags(com.jovx.api.partners.dto.PartnerDtos.PublicStorePage page) {
    return page.items().stream().map(PublicStoreItem::favourite).toList();
  }

  @Test
  void everyStoreOfAFavouritePartnerIsAFavouriteAndTheGuestListLeavesTheFlagOut() throws Exception {
    threePartners();
    when(repository.partnersOf(MEMBER)).thenReturn(Set.of(PARTNER_A));

    var mine = service.stores(MEMBER, SESSION, "MEMBER", null, null, null, null, null, "NAME", null, null, null, null,
        null);

    verify(actors).requireRole(MEMBER, SESSION, "MEMBER");
    assertEquals(List.of("ب 1", "ب 2", "ت", "ث"), names(mine));
    assertEquals(List.of(true, true, false, false), flags(mine), "both stores of the partner, none of the others");
    assertEquals(4, mine.total());

    var guest = directory.stores(null, null, null, null, "NAME", null, null, null, null);
    assertEquals(Arrays.asList(null, null, null, null), flags(guest));
    // The public wire answer is unchanged: no favourite key at all, while the member answer has it.
    var json = JsonMapper.builder().build();
    assertFalse(json.readTree(json.writeValueAsString(guest)).path("items").get(0).has("favourite"));
    assertTrue(json.readTree(json.writeValueAsString(mine)).path("items").get(0).path("favourite").asBoolean());
    assertFalse(json.readTree(json.writeValueAsString(mine)).path("items").get(3).path("favourite").asBoolean());
  }

  @Test
  void favouritesOnlyKeepsTheStoresOfMarkedPartnersAndEveryOtherFilterStillApplies() {
    threePartners();
    when(repository.partnersOf(MEMBER)).thenReturn(Set.of(PARTNER_A, PARTNER_C, new UUID(5, 99)));

    var only = service.stores(MEMBER, SESSION, "FAMILY_MEMBER", true, null, null, null, null, "DISCOUNT_DESC", null,
        null, null, null, null);

    verify(actors).requireRole(MEMBER, SESSION, "FAMILY_MEMBER");
    assertEquals(List.of("ث", "ب 1", "ب 2"), names(only), "the order of the sort, without the unmarked partner");
    assertEquals(3, only.total(), "total counts the narrowed list");
    assertEquals(List.of(true, true, true), flags(only));
    assertEquals(0, service.stores(MEMBER, SESSION, "MEMBER", true, null, null, null, "GOLD", null, null, null, null,
        null, null).total(), "the tier filter still applies");

    var paged = service.stores(MEMBER, SESSION, "MEMBER", true, null, null, null, null, "NAME", null, null, 1, 1, null);
    assertEquals(List.of("ب 2"), names(paged));
    assertEquals(3, paged.total());

    for (Boolean off : new Boolean[] {null, false})
      assertEquals(4, service.stores(MEMBER, SESSION, "MEMBER", off, null, null, null, null, null, null, null, null,
          null, null).total(), String.valueOf(off));
  }

  @Test
  void favouritesOnlyNarrowsFirstAndTheRandomOrderOfTheMarkedPartnersIsTheSameAsInTheFullShuffle() {
    threePartners();
    when(repository.partnersOf(MEMBER)).thenReturn(Set.of(PARTNER_A, PARTNER_C));

    var full = service.stores(MEMBER, SESSION, "MEMBER", false, null, null, null, null, "RANDOM", null, null, null, null,
        null, "9");
    var only = service.stores(MEMBER, SESSION, "MEMBER", true, null, null, null, null, "RANDOM", null, null, null, null,
        null, "9");

    assertEquals(4, full.total());
    assertEquals(3, only.total(), "narrowed before the order and the paging");
    assertEquals(List.of(true, true, true), flags(only));
    var partnersOfOnly = Set.of("ب 1", "ب 2", "ث");
    assertEquals(names(full).stream().filter(partnersOfOnly::contains).toList(), names(only),
        "the marked partners keep their relative order of the full shuffle");
    var paged = service.stores(MEMBER, SESSION, "MEMBER", true, null, null, null, null, "RANDOM", null, null, 1, 1, null,
        "9");
    assertEquals(names(only).subList(1, 2), names(paged));
    assertEquals(3, paged.total());
    assertEquals("INVALID_QUERY", assertThrows(DomainException.class, () -> service.stores(MEMBER, SESSION, "MEMBER",
        true, null, null, null, null, "RANDOM", null, null, null, null, null, null)).code());
  }

  @Test
  void aMemberWithoutFavouritesGetsAnEmptyListWhenAskingForThemOnly() {
    threePartners();
    var none = service.stores(MEMBER, SESSION, "MEMBER", true, null, null, null, null, null, null, null, null, null,
        null);
    assertEquals(0, none.total());
    assertEquals(List.of(), none.items());
  }

  @Test
  void theSameQueryRulesApplyAsOnThePublicRoute() {
    threePartners();
    for (Runnable bad : List.<Runnable>of(
        () -> service.stores(MEMBER, SESSION, "MEMBER", true, null, null, null, "PLATINUM", null, null, null, null,
            null, null),
        () -> service.stores(MEMBER, SESSION, "MEMBER", false, null, null, null, null, "CHEAPEST", null, null, null,
            null, null),
        () -> service.stores(MEMBER, SESSION, "MEMBER", null, null, null, null, null, null, null, null, null, 51,
            null),
        () -> service.stores(MEMBER, SESSION, "MEMBER", null, null, null, null, null, null, null, null, null, null,
            "yes")))
      assertEquals("INVALID_QUERY", assertThrows(DomainException.class, bad::run).code());
  }

  @Test
  void theIdsOfTheFavouritesAreTheAccountsOwnInTheOrderOfTheirText() {
    // UUID.compareTo puts a negative most-significant half first; the text order puts "ffff..." last.
    UUID high = new UUID(-1, 7), low = new UUID(0, 9);
    when(repository.partnersOf(MEMBER)).thenReturn(Set.of(PARTNER_C, high, PARTNER_A, low, PARTNER_B));

    var ids = service.favouriteIds(MEMBER, SESSION, "MEMBER");

    verify(actors).requireRole(MEMBER, SESSION, "MEMBER");
    assertEquals(List.of(low, PARTNER_A, PARTNER_B, PARTNER_C, high), ids.partnerIds());
    assertEquals(ids.partnerIds().stream().map(UUID::toString).sorted().toList(),
        ids.partnerIds().stream().map(UUID::toString).toList());
    verify(repository, only()).partnersOf(MEMBER);
  }

  @Test
  void anAccountWithoutFavouritesGetsAnEmptyListOfIds() {
    var ids = service.favouriteIds(MEMBER, SESSION, "MEMBER");

    assertEquals(List.of(), ids.partnerIds());
    verify(actors).requireRole(MEMBER, SESSION, "MEMBER");
  }

  @Test
  void aFamilyAccountsFavouriteIdsAreSeparateFromTheMembers() {
    UUID family = new UUID(1, 3), familySession = new UUID(1, 4);
    when(repository.partnersOf(MEMBER)).thenReturn(Set.of(PARTNER_B, PARTNER_A));
    when(repository.partnersOf(family)).thenReturn(Set.of(PARTNER_C));

    assertEquals(List.of(PARTNER_A, PARTNER_B), service.favouriteIds(MEMBER, SESSION, "MEMBER").partnerIds());
    assertEquals(List.of(PARTNER_C), service.favouriteIds(family, familySession, "FAMILY_MEMBER").partnerIds());

    verify(actors).requireRole(family, familySession, "FAMILY_MEMBER");
    verify(repository).partnersOf(family);
  }

  @Test
  void anActivePartnerWithAnActiveStoreBecomesAFavouriteAndMarkingItAgainIsTheSameWrite() {
    when(repository.listed(PARTNER_A)).thenReturn(true);

    service.add(MEMBER, SESSION, "MEMBER", PARTNER_A);
    service.add(MEMBER, SESSION, "MEMBER", PARTNER_A);

    var order = inOrder(actors, repository);
    order.verify(actors).requireRole(MEMBER, SESSION, "MEMBER");
    order.verify(repository).listed(PARTNER_A);
    order.verify(repository).add(MEMBER, PARTNER_A, NOW);
    verify(repository, times(2)).add(MEMBER, PARTNER_A, NOW);
  }

  @Test
  void aPartnerMembersCannotSeeIsNotFoundAndNothingIsWritten() {
    // Unknown, pending, suspended, terminated, or active without an active store: the repository says not listed.
    when(repository.listed(any())).thenReturn(false);

    var refused = assertThrows(DomainException.class, () -> service.add(MEMBER, SESSION, "MEMBER", PARTNER_B));

    assertEquals(Kind.NOT_FOUND, refused.kind());
    assertEquals("PARTNER_NOT_FOUND", refused.code());
    verify(repository, never()).add(any(), any(), any());
  }

  @Test
  void aFavouriteCanAlwaysBeDroppedWhateverBecameOfThePartner() {
    service.remove(MEMBER, SESSION, "FAMILY_MEMBER", PARTNER_B);

    var order = inOrder(actors, repository);
    order.verify(actors).requireRole(MEMBER, SESSION, "FAMILY_MEMBER");
    order.verify(repository).remove(MEMBER, PARTNER_B);
    verify(repository, never()).listed(any());
  }

  @Test
  void onlyMemberAndFamilyAccountsWithALiveSessionHaveFavourites() {
    for (String role : Arrays.asList("PARTNER", "ADMIN", "PARTNER_EMPLOYEE", null)) {
      for (Runnable call : calls(role)) {
        var refused = assertThrows(DomainException.class, call::run);
        assertEquals(Kind.FORBIDDEN, refused.kind(), String.valueOf(role));
      }
    }
    verifyNoInteractions(actors);
    verify(repository, never()).add(any(), any(), any());
    verify(repository, never()).remove(any(), any());
    verify(repository, never()).partnersOf(any());

    // The role of the token is checked against the stored account and its session before anything is read.
    doThrow(new DomainException(Kind.FORBIDDEN, "ACCESS_REVOKED")).when(actors).requireRole(MEMBER, SESSION, "MEMBER");
    for (Runnable call : calls("MEMBER"))
      assertEquals("ACCESS_REVOKED", assertThrows(DomainException.class, call::run).code());
    verify(repository, never()).add(any(), any(), any());
    verify(repository, never()).remove(any(), any());
    verify(repository, never()).partnersOf(any());
    verify(repository, never()).listed(any());
  }

  private List<Runnable> calls(String role) {
    return List.of(
        () -> service.stores(MEMBER, SESSION, role, true, null, null, null, null, null, null, null, null, null, null),
        () -> service.favouriteIds(MEMBER, SESSION, role),
        () -> service.add(MEMBER, SESSION, role, PARTNER_A),
        () -> service.remove(MEMBER, SESSION, role, PARTNER_A));
  }

  @Test
  void erasingAnAccountsFavouritesJoinsTheCallersTransaction() {
    var erasure = new PartnerFavouriteErasureService(repository);
    assertThrows(IllegalStateException.class, () -> erasure.eraseAccount(MEMBER));
    verify(repository, never()).eraseAccount(any());

    TransactionSynchronizationManager.setActualTransactionActive(true);
    try {
      erasure.eraseAccount(MEMBER);
    } finally {
      TransactionSynchronizationManager.setActualTransactionActive(false);
    }
    verify(repository).eraseAccount(MEMBER);
  }
}
