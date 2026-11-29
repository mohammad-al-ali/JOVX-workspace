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

/** The savings card: the holder reads the purchases, a family account only the household total. */
class MemberSavingsTest {
  private static final Instant NOW = Instant.parse("2026-11-29T09:00:00Z");
  private final SalesRepository repository = mock(SalesRepository.class);
  private final SaleViews views = mock(SaleViews.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final Households households = mock(Households.class);
  private final SalesReadService service = new SalesReadService(repository, mock(Sellers.class), views, actors,
      households, new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID holder = UUID.randomUUID();
  private final UUID sara = UUID.randomUUID();
  private final UUID omar = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();

  private void aHouseholdOfThree() {
    var household = Optional.of(new Household(holder, List.of(sara, omar)));
    when(households.of(holder)).thenReturn(household);
    when(households.of(sara)).thenReturn(household);
    // {purchases, saved, points} over the holder's completed sales.
    when(repository.memberTotals(holder)).thenReturn(new long[] {2, 15_000, 75});
  }

  private Sale sale() {
    return new Sale(UUID.randomUUID(), UUID.randomUUID(), "digest", UUID.randomUUID(), UUID.randomUUID(), holder,
        UUID.randomUUID(), UUID.randomUUID(), SaleKind.FREE, "SYP", 100_000, 10_000, 90_000, null, 50,
        UUID.randomUUID(), NOW, SaleStatus.COMPLETED, null);
  }

  @Test
  void theHolderReadsTheHouseholdTotalAndTheCompletedPurchases() {
    aHouseholdOfThree();
    var sale = sale();
    var view = mock(SaleView.class);
    when(repository.memberCompletedSales(holder, 0, 30)).thenReturn(List.of(sale));
    when(repository.lines(List.of(sale.id()))).thenReturn(Map.of());
    when(views.sales(List.of(sale), Map.of())).thenReturn(List.of(view));

    var savings = service.memberSavings(holder, session, "MEMBER", 0, 30);

    assertTrue(savings.holder());
    assertEquals(3, savings.householdSize());
    assertEquals(15_000, savings.familySavings());
    assertEquals(15_000, savings.personalSavings());
    assertEquals(2, savings.purchases());
    assertEquals(List.of(view), savings.items());
    verify(actors).requireRole(holder, session, "MEMBER");
    verify(repository, never()).memberSales(any(), anyInt(), anyInt());
  }

  @Test
  void aFamilyAccountReadsTheHouseholdTotalAndNoPurchases() {
    aHouseholdOfThree();

    var savings = service.memberSavings(sara, session, "FAMILY_MEMBER", 0, 30);

    assertFalse(savings.holder());
    assertEquals(3, savings.householdSize());
    assertEquals(15_000, savings.familySavings());
    assertEquals(0, savings.personalSavings());
    assertEquals(0, savings.purchases());
    assertEquals(List.of(), savings.items());
    verify(actors).requireRole(sara, session, "FAMILY_MEMBER");
    verify(repository, never()).memberCompletedSales(any(), anyInt(), anyInt());
    verifyNoInteractions(views);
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
