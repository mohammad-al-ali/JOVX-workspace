package com.jovx.api.sales.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.membership.api.Households;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.sales.dto.SalesDtos.DailySalesView;
import com.jovx.api.sales.model.SalesModels.*;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.security.api.ActorAccess;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** The partner's dashboard: one bar per Damascus day, and a list narrowed by period and status. */
class SalesDashboardTest {
  /** 01:30 on 28 December in Damascus, still the 27th in UTC. */
  private static final Instant NOW = Instant.parse("2026-12-27T22:30:00Z");
  private final SalesRepository repository = mock(SalesRepository.class);
  private final Sellers sellers = mock(Sellers.class);
  private final SaleViews views = mock(SaleViews.class);
  private final SalesReadService service = new SalesReadService(repository, sellers, views, mock(ActorAccess.class),
      mock(Households.class), new TransactionTemplate(mock(PlatformTransactionManager.class)),
      Clock.fixed(NOW, ZoneOffset.UTC), mock(PartnerLookup.class));
  private final UUID owner = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();

  private void signedInAsOwner() {
    var seller = new Sellers.Seller(owner, mock(PartnerLookup.PartnerRef.class), true, Map.of(), Set.of());
    when(sellers.of(owner, session, "PARTNER")).thenReturn(seller);
    when(repository.totals(any(), any())).thenReturn(new Totals(3, 2, 30_000, 3_000, 27_000, 540));
    when(repository.topProducts(any(), any(), anyInt())).thenReturn(List.of());
  }

  @Test
  void aWeekHasOneEntryPerDamascusDayAndSilentDaysReadZero() {
    signedInAsOwner();
    var today = LocalDate.of(2026, 12, 28);
    when(repository.daily(any(), any()))
        .thenReturn(List.of(new DailySales(today, 2, 18_000), new DailySales(today.minusDays(6), 1, 9_000)));

    var daily = service.summary(owner, session, "PARTNER", null, 7).daily();

    assertEquals(7, daily.size());
    assertEquals(new DailySalesView(today.minusDays(6), 1, 9_000), daily.getFirst());
    assertEquals(new DailySalesView(today.minusDays(5), 0, 0), daily.get(1));
    assertEquals(new DailySalesView(today, 2, 18_000), daily.getLast());
  }

  @Test
  void theListIsNarrowedToThePeriodAndTheStatus() {
    signedInAsOwner();
    when(repository.sales(any(), any(), any(), anyInt(), anyInt())).thenReturn(List.of());

    service.history(owner, session, "PARTNER", null, 1, "CANCELLED", 0, 20);
    service.history(owner, session, "PARTNER", null, null, " ", 20, 20);

    // Today starts at Damascus midnight, which is 21:00 UTC the day before.
    verify(repository).sales(any(), eq(Instant.parse("2026-12-27T21:00:00Z")), eq(SaleStatus.CANCELLED), eq(0), eq(20));
    verify(repository).sales(any(), isNull(), isNull(), eq(20), eq(20));
  }

  @Test
  void anUnknownPeriodOrStatusIsRefused() {
    var period = assertThrows(DomainException.class,
        () -> service.history(owner, session, "PARTNER", null, 2, null, 0, 20));
    var status = assertThrows(DomainException.class,
        () -> service.history(owner, session, "PARTNER", null, null, "PAID", 0, 20));
    assertEquals("INVALID_PERIOD", period.code());
    assertEquals("INVALID_QUERY", status.code());
  }
}
