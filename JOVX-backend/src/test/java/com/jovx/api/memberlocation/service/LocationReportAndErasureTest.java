package com.jovx.api.memberlocation.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.memberlocation.dto.LocationDtos.LocationCellView;
import com.jovx.api.memberlocation.model.LocationAggregate;
import com.jovx.api.memberlocation.model.LocationAggregate.Area;
import com.jovx.api.memberlocation.model.ReportSnapshot;
import com.jovx.api.memberlocation.repository.LocationReportRepository;
import com.jovx.api.memberlocation.repository.MemberLocationRepository;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

class LocationReportAndErasureTest {
  /** Noon in Damascus (UTC+3). */
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private static final LocalDate TODAY = LocalDate.parse("2026-11-26");
  private final MemberLocationRepository locations = mock(MemberLocationRepository.class);
  private final LocationReportRepository snapshots = mock(LocationReportRepository.class);
  private final AdministrationAccess access = mock(AdministrationAccess.class);
  private final MemberRecords members = mock(MemberRecords.class);
  private final Clock clock = mock(Clock.class);
  private final LocationReportService reports = new LocationReportService(locations, snapshots, access, members,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), clock);
  private final UUID admin = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();

  @BeforeEach
  void noon() {
    when(clock.instant()).thenReturn(NOW);
  }

  /** Twelve saved positions in one square, six of them by card holders. */
  private void sixCountableMembers() {
    var saved = new HashMap<UUID, Area>();
    var holders = new HashSet<UUID>();
    for (int i = 0; i < 12; i++) {
      var id = UUID.randomUUID();
      saved.put(id, new Area(335, 362));
      if (i < 6) holders.add(id);
    }
    // A card holder who saved nothing counts nowhere.
    holders.add(UUID.randomUUID());
    when(locations.areas()).thenReturn(saved);
    when(members.currentCardHolders(any())).thenReturn(holders);
  }

  private ReportSnapshot stored(LocalDate day) {
    var snapshot = new ReportSnapshot(day, NOW.minusSeconds(3600), new LocationAggregate(List.of(), 15));
    when(snapshots.latest()).thenReturn(Optional.of(snapshot));
    return snapshot;
  }

  @Test
  void theFirstRequestOfADayTakesAndStoresTheRoundedCounts() {
    sixCountableMembers();

    var report = reports.report(admin, session);

    assertEquals(List.of(new LocationCellView(33.5, 36.2, 5)), report.cells());
    assertEquals(0, report.suppressedMemberCount());
    assertEquals(NOW, report.generatedAt());
    assertEquals(0.1, report.cellSizeDegrees());
    assertEquals(5, report.minimumCellCount());
    assertEquals(5, report.countGranularity());
    var taken = ArgumentCaptor.forClass(ReportSnapshot.class);
    var order = inOrder(access, snapshots, clock, locations, members);
    order.verify(access).require(admin, session, "member.location.report");
    order.verify(snapshots).lock();
    order.verify(clock).instant();
    order.verify(snapshots).latest();
    order.verify(locations).areas();
    order.verify(members).currentCardHolders(NOW);
    order.verify(snapshots).replace(taken.capture());
    assertEquals(TODAY, taken.getValue().day());
    assertEquals(List.of(new LocationAggregate.AreaCount(new Area(335, 362), 5)),
        taken.getValue().aggregate().areas());
  }

  @Test
  void laterTheSameDayAnswersTheStoredReportWithoutCountingAgain() {
    var snapshot = stored(TODAY);

    var report = reports.report(admin, session);

    assertEquals(snapshot.generatedAt(), report.generatedAt());
    assertEquals(15, report.suppressedMemberCount());
    verifyNoInteractions(locations, members);
    verify(snapshots, never()).replace(any());
  }

  /** The day turns at midnight in Damascus, three hours before midnight UTC. */
  @Test
  void aNewDamascusDayTakesANewReport() {
    sixCountableMembers();
    stored(TODAY);
    when(clock.instant()).thenReturn(Instant.parse("2026-11-26T20:59:59Z"));
    reports.report(admin, session);
    verify(snapshots, never()).replace(any());

    when(clock.instant()).thenReturn(Instant.parse("2026-11-26T21:00:00Z"));
    var report = reports.report(admin, session);
    assertEquals(Instant.parse("2026-11-26T21:00:00Z"), report.generatedAt());
    verify(snapshots).replace(any());
  }

  /** Another server whose clock runs behind must not take yesterday's report again. */
  @Test
  void aClockBehindTheStoredDayAnswersTheStoredReport() {
    stored(TODAY.plusDays(1));
    reports.report(admin, session);
    verifyNoInteractions(locations, members);
    verify(snapshots, never()).replace(any());
  }

  @Test
  void aRefusedAdministratorReadsNothing() {
    doThrow(new IllegalStateException("FORBIDDEN")).when(access).require(admin, session, "member.location.report");
    assertThrows(IllegalStateException.class, () -> reports.report(admin, session));
    verifyNoInteractions(locations, snapshots, members);
  }

  @Test
  void erasureRemovesThePositionAndTheWithdrawalInsideTheCallersTransaction() {
    var erasure = new LocationErasureService(locations);
    var member = UUID.randomUUID();
    assertThrows(IllegalStateException.class, () -> erasure.eraseMember(member));
    verifyNoInteractions(locations);

    TransactionSynchronizationManager.setActualTransactionActive(true);
    try {
      erasure.eraseMember(member);
    } finally {
      TransactionSynchronizationManager.setActualTransactionActive(false);
    }
    verify(locations).erase(member);
    verifyNoInteractions(snapshots);
  }
}
