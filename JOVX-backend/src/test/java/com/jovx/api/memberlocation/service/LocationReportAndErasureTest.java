package com.jovx.api.memberlocation.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.memberlocation.dto.LocationDtos.LocationCellView;
import com.jovx.api.memberlocation.model.LocationAggregate.Area;
import com.jovx.api.memberlocation.repository.MemberLocationRepository;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

class LocationReportAndErasureTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private final MemberLocationRepository repository = mock(MemberLocationRepository.class);
  private final AdministrationAccess access = mock(AdministrationAccess.class);
  private final MemberRecords members = mock(MemberRecords.class);
  private final LocationReportService reports = new LocationReportService(repository, access, members,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID admin = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();

  @Test
  void onlyCurrentMembersAreCounted() {
    var area = new Area(335, 362);
    var saved = new HashMap<UUID, Area>();
    var current = new HashSet<UUID>();
    for (int i = 0; i < 12; i++) {
      var id = UUID.randomUUID();
      saved.put(id, area);
      if (i < 6) current.add(id);
    }
    // A current member who saved nothing counts nowhere.
    current.add(UUID.randomUUID());
    when(repository.areas()).thenReturn(saved);
    when(members.currentAccounts(NOW)).thenReturn(current);

    var report = reports.report(admin, session);

    assertEquals(List.of(new LocationCellView(33.5, 36.2, 5)), report.cells());
    assertEquals(0, report.suppressedMemberCount());
    assertEquals(NOW, report.generatedAt());
    assertEquals(0.1, report.cellSizeDegrees());
    assertEquals(5, report.minimumCellCount());
    assertEquals(5, report.countGranularity());
    var order = inOrder(access, repository);
    order.verify(access).require(admin, session, "member.location.report");
    order.verify(repository).areas();
  }

  @Test
  void aRefusedAdministratorReadsNothing() {
    doThrow(new IllegalStateException("FORBIDDEN")).when(access).require(admin, session, "member.location.report");
    assertThrows(IllegalStateException.class, () -> reports.report(admin, session));
    verifyNoInteractions(repository, members);
  }

  @Test
  void erasureJoinsTheCallersTransaction() {
    var erasure = new LocationErasureService(repository);
    var member = UUID.randomUUID();
    assertThrows(IllegalStateException.class, () -> erasure.eraseMember(member));
    verifyNoInteractions(repository);

    TransactionSynchronizationManager.setActualTransactionActive(true);
    try {
      erasure.eraseMember(member);
    } finally {
      TransactionSynchronizationManager.setActualTransactionActive(false);
    }
    verify(repository).delete(member);
  }
}
