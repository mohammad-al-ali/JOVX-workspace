package com.jovx.api.sales.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.Households;
import com.jovx.api.membership.api.Households.Household;
import com.jovx.api.sales.dto.SalesDtos.SaleView;
import com.jovx.api.sales.model.SalesModels.*;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.security.api.ActorAccess;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The savings card. The owner's example: Sara bought with her QR code and saved 10,000, the holder bought
 * and saved 5,000, Omar bought nothing.
 */
class MemberSavingsTest {
  private static final Instant NOW = Instant.parse("2026-11-29T09:00:00Z");
  private final SalesRepository repository = mock(SalesRepository.class);
  private final SaleViews views = mock(SaleViews.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final Households households = mock(Households.class);
  private final SalesReadService service = new SalesReadService(repository, mock(Sellers.class), views, actors,
      households, new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC),
      mock(com.jovx.api.partners.api.PartnerLookup.class));
  private final UUID holder = UUID.randomUUID();
  private final UUID sara = UUID.randomUUID();
  private final UUID omar = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();

  private void aHouseholdOfThree() {
    var household = Optional.of(new Household(holder, List.of(sara, omar)));
    for (UUID account : List.of(holder, sara, omar)) when(households.of(account)).thenReturn(household);
    // {purchases, saved, points} over every completed sale of the card.
    when(repository.memberTotals(holder)).thenReturn(new long[] {2, 15_000, 75});
    // {purchases, saved} of each person; null is the holder.
    when(repository.buyerTotals(holder, null)).thenReturn(new long[] {1, 5_000});
    when(repository.buyerTotals(holder, sara)).thenReturn(new long[] {1, 10_000});
    when(repository.buyerTotals(holder, omar)).thenReturn(new long[] {0, 0});
  }

  private Sale sale(UUID buyer) {
    return new Sale(UUID.randomUUID(), UUID.randomUUID(), "digest", UUID.randomUUID(), UUID.randomUUID(), holder,
        UUID.randomUUID(), UUID.randomUUID(), SaleKind.FREE, "SYP", 100_000, 10_000, 90_000, null, 50,
        UUID.randomUUID(), NOW, SaleStatus.COMPLETED, null, buyer, null);
  }

  @Test
  void theHolderReadsTheHouseholdTotalOwnSavingsAndEveryPurchaseOfTheCard() {
    aHouseholdOfThree();
    var sales = List.of(sale(sara), sale(null));
    var shown = List.of(mock(SaleView.class), mock(SaleView.class));
    when(repository.memberCompletedSales(holder, 0, 30)).thenReturn(sales);
    when(repository.lines(sales.stream().map(Sale::id).toList())).thenReturn(Map.of());
    when(views.sales(sales, Map.of())).thenReturn(shown);

    var savings = service.memberSavings(holder, session, "MEMBER", 0, 30);

    assertTrue(savings.holder());
    assertEquals(3, savings.householdSize());
    assertEquals(15_000, savings.familySavings());
    assertEquals(5_000, savings.personalSavings());
    assertEquals(1, savings.purchases());
    assertEquals(shown, savings.items());
    verify(actors).requireRole(holder, session, "MEMBER");
    verify(repository, never()).memberSales(any(), any(), any(), anyInt(), anyInt());
  }

  @Test
  void aFamilyAccountReadsTheHouseholdTotalAndOnlyWhatItBought() {
    aHouseholdOfThree();
    var sales = List.of(sale(sara));
    var shown = List.of(mock(SaleView.class));
    when(repository.buyerCompletedSales(holder, sara, 0, 30)).thenReturn(sales);
    when(repository.lines(List.of(sales.getFirst().id()))).thenReturn(Map.of());
    when(views.sales(sales, Map.of())).thenReturn(shown);

    var savings = service.memberSavings(sara, session, "FAMILY_MEMBER", 0, 30);

    assertFalse(savings.holder());
    assertEquals(3, savings.householdSize());
    assertEquals(15_000, savings.familySavings());
    assertEquals(10_000, savings.personalSavings());
    assertEquals(1, savings.purchases());
    assertEquals(shown, savings.items());
    verify(actors).requireRole(sara, session, "FAMILY_MEMBER");
    verify(repository, never()).memberCompletedSales(any(), anyInt(), anyInt());
  }

  @Test
  void aFamilyAccountThatBoughtNothingStillReadsTheHouseholdTotal() {
    aHouseholdOfThree();
    var savings = service.memberSavings(omar, session, "FAMILY_MEMBER", 0, 30);
    assertEquals(15_000, savings.familySavings());
    assertEquals(0, savings.personalSavings());
    assertEquals(0, savings.purchases());
  }

  @Test
  void anAccountOutsideAnyHouseholdHasNoSavings() {
    when(households.of(omar)).thenReturn(Optional.empty());
    var failure = assertThrows(DomainException.class, () -> service.memberSavings(omar, session, "FAMILY_MEMBER", 0, 30));
    assertEquals("MEMBER_NOT_FOUND", failure.code());
    assertEquals(Kind.NOT_FOUND, failure.kind());
    verifyNoInteractions(repository);
  }

  @Test
  void otherRolesAreRefusedBeforeAnythingIsRead() {
    for (String role : List.of("PARTNER", "PARTNER_EMPLOYEE", "ADMIN", "SUPER_ADMIN")) {
      var failure = assertThrows(DomainException.class, () -> service.memberSavings(holder, session, role, 0, 30));
      assertEquals(Kind.FORBIDDEN, failure.kind());
    }
    verifyNoInteractions(actors, households, repository);
  }
}
