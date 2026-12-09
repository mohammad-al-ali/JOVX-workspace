package com.jovx.api.sales.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.Households;
import com.jovx.api.membership.api.Households.Household;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.sales.dto.SalesDtos.SaleView;
import com.jovx.api.sales.model.SalesModels.*;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.security.api.ActorAccess;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** The savings history: search, Damascus days and sort (owner decisions 2026-12-08). */
class MemberPurchasesTest {
  private static final Instant NOW = Instant.parse("2026-12-08T09:00:00Z");
  private final SalesRepository repository = mock(SalesRepository.class);
  private final SaleViews views = mock(SaleViews.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final Households households = mock(Households.class);
  private final SalesReadService service = new SalesReadService(repository, mock(Sellers.class), views, actors,
      households, new TransactionTemplate(mock(PlatformTransactionManager.class)),
      Clock.fixed(NOW, ZoneOffset.UTC), partners);
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID sara = UUID.randomUUID();

  {
    // The member holds the card; sara is a family account on it.
    var household = Optional.of(new Household(member, List.of(sara)));
    when(households.of(member)).thenReturn(household);
    when(households.of(sara)).thenReturn(household);
  }

  private PurchaseFilter filterOf(String q, String from, String to, String sort) {
    when(repository.memberTotals(member)).thenReturn(new long[] {4, 20_000, 100});
    service.memberPurchases(member, session, "MEMBER", q, from, to, sort, 0, 30);
    var captor = ArgumentCaptor.forClass(PurchaseFilter.class);
    verify(repository).memberSales(eq(member), isNull(), captor.capture(), eq(0), eq(30));
    verify(repository).memberMatching(member, null, captor.getValue());
    return captor.getValue();
  }

  private void refused(String code, String q, String from, String to, String sort) {
    var failure = assertThrows(DomainException.class,
        () -> service.memberPurchases(member, session, "MEMBER", q, from, to, sort, 0, 30));
    assertEquals(code, failure.code());
    assertEquals(Kind.INVALID, failure.kind());
  }

  @Test
  void withoutFiltersEverySaleNewestFirstAndTheLifetimeTotals() {
    var sales = List.of(new Sale(UUID.randomUUID(), UUID.randomUUID(), "digest", UUID.randomUUID(),
        UUID.randomUUID(), member, UUID.randomUUID(), UUID.randomUUID(), SaleKind.FREE, "SYP", 100_000, 10_000,
        90_000, null, 50, UUID.randomUUID(), NOW, SaleStatus.CANCELLED, NOW, null, null));
    var shown = List.of(mock(SaleView.class));
    when(repository.memberSales(eq(member), isNull(), any(), eq(0), eq(30))).thenReturn(sales);
    when(repository.lines(List.of(sales.getFirst().id()))).thenReturn(Map.of());
    when(views.sales(sales, Map.of())).thenReturn(shown);
    when(repository.memberTotals(member)).thenReturn(new long[] {4, 20_000, 100});
    when(repository.memberMatching(eq(member), isNull(), any())).thenReturn(7L);

    var page = service.memberPurchases(member, session, "MEMBER", " ", "", null, "", 0, 30);

    assertEquals(4, page.purchases());
    assertEquals(20_000, page.totalSavings());
    assertEquals(100, page.totalPoints());
    assertEquals(7, page.matching());
    assertEquals(shown, page.items());
    verify(repository).memberSales(member, null, PurchaseFilter.NONE, 0, 30);
    verify(actors).requireRole(member, session, "MEMBER");
    verifyNoInteractions(partners);
  }

  @Test
  void theTextIsStrippedAndAlsoMatchesThePartnersNamedLikeIt() {
    var named = Set.of(UUID.randomUUID());
    when(partners.partnersNamed("مطعم")).thenReturn(named);
    var filter = filterOf("  مطعم ", null, null, null);
    assertEquals("مطعم", filter.text());
    assertEquals(named, filter.partners());
    assertEquals(PurchaseSort.NEWEST, filter.sort());
  }

  @Test
  void daysAreDamascusCalendarDaysWithBothEndsIncluded() {
    var filter = filterOf(null, "2026-12-01", "2026-12-07", "SAVINGS_DESC");
    // Damascus is UTC+3: its midnight is 21:00 UTC the evening before.
    assertEquals(Instant.parse("2026-11-30T21:00:00Z"), filter.from());
    assertEquals(Instant.parse("2026-12-07T21:00:00Z"), filter.until());
    assertEquals(PurchaseSort.SAVINGS_DESC, filter.sort());
  }

  @Test
  void eitherEndAloneAndOneDay() {
    var after = filterOf(null, "2026-12-08", null, "AMOUNT_DESC");
    assertEquals(Instant.parse("2026-12-07T21:00:00Z"), after.from());
    assertNull(after.until());
    assertEquals(PurchaseSort.AMOUNT_DESC, after.sort());
    reset(repository);
    var before = filterOf(null, null, "2026-12-08", null);
    assertNull(before.from());
    assertEquals(Instant.parse("2026-12-08T21:00:00Z"), before.until());
    reset(repository);
    var day = filterOf(null, "2026-12-08", "2026-12-08", null);
    assertEquals(Duration.ofDays(1), Duration.between(day.from(), day.until()));
  }

  @Test
  void badValuesAreRefusedBeforeAnythingIsRead() {
    refused("INVALID_QUERY", "a".repeat(101), null, null, null);
    refused("INVALID_QUERY", "a\u0000b", null, null, null);
    for (String day : List.of("2026-13-01", "2026-02-30", "08-12-2026", "2026-12-08T00:00:00Z", "+12026-01-01", "x"))
      refused("INVALID_QUERY", null, day, null, null);
    refused("INVALID_QUERY", null, null, "2026/12/08", null);
    for (String sort : List.of("newest", "OLDEST", "NAME"))
      refused("INVALID_QUERY", null, null, null, sort);
    refused("INVALID_PERIOD", null, "2026-12-08", "2026-12-07", null);
    verifyNoInteractions(repository, actors, partners, households);
  }

  @Test
  void aHundredCharactersAreAccepted() {
    var filter = filterOf("ب".repeat(100), null, null, null);
    assertEquals(100, filter.text().length());
  }

  @Test
  void theSessionIsCheckedBeforeTheSalesAreRead() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(actors).requireRole(member, session, "MEMBER");
    assertThrows(DomainException.class, () -> service.memberPurchases(member, session, "MEMBER", "x", null, null, null, 0, 30));
    verify(repository, never()).memberSales(any(), any(), any(), anyInt(), anyInt());
    verifyNoInteractions(partners);
  }

  @Test
  void aFamilyAccountReadsOnlyWhatItsOwnQrCodeBoughtWithItsOwnTotals() {
    var shown = List.of(mock(SaleView.class));
    when(repository.memberSales(eq(member), eq(sara), any(), eq(0), eq(30))).thenReturn(List.of());
    when(repository.lines(List.of())).thenReturn(Map.of());
    when(views.sales(List.of(), Map.of())).thenReturn(shown);
    when(repository.buyerTotals(member, sara)).thenReturn(new long[] {2, 3_000, 40});
    when(repository.memberMatching(eq(member), eq(sara), any())).thenReturn(2L);

    var page = service.memberPurchases(sara, session, "FAMILY_MEMBER", null, "2026-12-01", null, null, 0, 30);

    assertEquals(2, page.purchases());
    assertEquals(3_000, page.totalSavings());
    assertEquals(40, page.totalPoints());
    assertEquals(2, page.matching());
    assertEquals(shown, page.items());
    verify(actors).requireRole(sara, session, "FAMILY_MEMBER");
    verify(repository, never()).memberTotals(any());
    verify(repository, never()).memberSales(eq(member), isNull(), any(), anyInt(), anyInt());
  }

  @Test
  void otherRolesAndAccountsWithoutACardAreRefused() {
    var forbidden = assertThrows(DomainException.class,
        () -> service.memberPurchases(member, session, "PARTNER", null, null, null, null, 0, 30));
    assertEquals("FORBIDDEN", forbidden.code());
    UUID stranger = UUID.randomUUID();
    when(households.of(stranger)).thenReturn(Optional.empty());
    var missing = assertThrows(DomainException.class,
        () -> service.memberPurchases(stranger, session, "MEMBER", null, null, null, null, 0, 30));
    assertEquals("MEMBER_NOT_FOUND", missing.code());
    verify(repository, never()).memberSales(any(), any(), any(), anyInt(), anyInt());
  }
}
