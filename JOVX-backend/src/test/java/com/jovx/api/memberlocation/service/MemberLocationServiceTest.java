package com.jovx.api.memberlocation.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.memberlocation.dto.LocationDtos.*;
import com.jovx.api.memberlocation.model.LocationModels.Location;
import com.jovx.api.memberlocation.model.LocationModels.SavedLocation;
import com.jovx.api.memberlocation.repository.MemberLocationRepository;
import com.jovx.api.security.api.ActionLimits;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class MemberLocationServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private final MemberLocationRepository repository = mock(MemberLocationRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final MemberRecords members = mock(MemberRecords.class);
  private final ActionLimits limits = mock(ActionLimits.class);
  private final MemberLocationService service = new MemberLocationService(repository, actors, members, limits,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final SavedLocation stored = new SavedLocation(12, NOW.minusSeconds(60), NOW.minusSeconds(50));
  private final String changes = "member-location:" + member;
  private final String requests = "member-location-request:" + member;

  @BeforeEach
  void aMember() {
    when(members.hold(member)).thenReturn(true);
  }

  private static SaveLocationRequest request(double latitude, double longitude, double accuracy, Instant captured) {
    return new SaveLocationRequest(latitude, longitude, accuracy, captured, true);
  }

  private MemberLocationView save(Instant captured) {
    return service.save(member, session, request(33.513807, 36.276528, 8.2, captured));
  }

  private DomainException refused(SaveLocationRequest request) {
    return assertThrows(DomainException.class, () -> service.save(member, session, request));
  }

  private void nothingWasSaved() {
    verify(repository, never()).saveIfNewer(any());
    verify(limits, never()).reserve(eq(changes), anyInt(), any());
  }

  @Test
  void aSaveHoldsTheMemberChecksTheSessionCountsAndStoresRoundedValues() {
    var view = save(NOW.minusSeconds(5));

    var order = inOrder(members, actors, repository, limits);
    order.verify(limits).reserve(requests, 60, Duration.ofHours(1));
    order.verify(members).hold(member);
    order.verify(actors).requireRole(member, session, "MEMBER");
    order.verify(repository).find(member);
    order.verify(repository).withdrawnAt(member);
    order.verify(limits).reserve(changes, 10, Duration.ofHours(1));
    var written = ArgumentCaptor.forClass(Location.class);
    order.verify(repository).saveIfNewer(written.capture());
    assertEquals(new BigDecimal("33.5138"), written.getValue().latitude());
    assertEquals(new BigDecimal("36.2765"), written.getValue().longitude());
    assertEquals(new MemberLocationView(new SavedLocationView(9, NOW.minusSeconds(5), NOW)), view,
        "accuracy rounded up to whole metres, and no coordinate in the answer");
  }

  @Test
  void aNewerCaptureReplacesTheStoredOne() {
    when(repository.find(member)).thenReturn(Optional.of(stored));
    save(stored.capturedAt().plusNanos(1_000));
    verify(repository).saveIfNewer(any());
  }

  /** A retry, and a delayed earlier request, even one that has become too old meanwhile. */
  @Test
  void aCaptureThatIsNotNewerChangesNothingAndIsNoChange() {
    when(repository.find(member)).thenReturn(Optional.of(stored));

    for (Instant captured : List.of(stored.capturedAt(), stored.capturedAt().plusNanos(999),
        stored.capturedAt().minusSeconds(1), NOW.minus(Duration.ofDays(30))))
      assertEquals(MemberLocationView.of(stored), save(captured));

    nothingWasSaved();
    verify(limits, times(4)).reserve(eq(requests), anyInt(), any());
  }

  /** A phone may run two minutes ahead, so a capture up to that long after the removal may predate it. */
  @Test
  void afterARemovalOnlyACaptureBeyondTheClockSkewIsAccepted() {
    Instant removed = NOW.minusSeconds(180);
    when(repository.withdrawnAt(member)).thenReturn(Optional.of(removed));

    for (Instant captured : List.of(removed.minusSeconds(30), removed, removed.plusSeconds(1),
        removed.plusSeconds(120))) {
      var failure = refused(request(1, 1, 1, captured));
      assertEquals("LOCATION_CAPTURE_BEFORE_WITHDRAWAL", failure.code());
      assertEquals(Kind.CONFLICT, failure.kind());
    }
    nothingWasSaved();

    save(removed.plusSeconds(120).plusNanos(1_000));
    verify(repository).saveIfNewer(any());
  }

  @Test
  void rightAfterARemovalAnAccurateClockMustWait() {
    when(repository.withdrawnAt(member)).thenReturn(Optional.of(NOW.minusSeconds(1)));
    assertEquals("LOCATION_CAPTURE_BEFORE_WITHDRAWAL", refused(request(1, 1, 1, NOW)).code());
    nothingWasSaved();
  }

  @Test
  void theCaptureTimeMustBeRecent() {
    assertEquals("LOCATION_CAPTURE_STALE", refused(request(1, 1, 1, NOW.minusSeconds(601))).code());
    assertEquals("LOCATION_CAPTURE_STALE", refused(request(1, 1, 1, Instant.MIN)).code());
    assertEquals("LOCATION_CAPTURE_IN_FUTURE", refused(request(1, 1, 1, NOW.plusSeconds(121))).code());
    assertEquals("LOCATION_CAPTURE_IN_FUTURE", refused(request(1, 1, 1, Instant.MAX)).code());
    nothingWasSaved();

    save(NOW.minusSeconds(600));
    save(NOW.plusSeconds(120));
    verify(repository, times(2)).saveIfNewer(any());
  }

  @Test
  void withoutConsentNothingIsReadOrWritten() {
    for (Boolean consent : Arrays.asList(false, null)) {
      var failure = refused(new SaveLocationRequest(1.0, 1.0, 1.0, NOW, consent));
      assertEquals("LOCATION_CONSENT_REQUIRED", failure.code());
      assertEquals(Kind.INVALID, failure.kind());
    }
    verifyNoInteractions(repository, members, actors);
    verify(limits, times(2)).reserve(requests, 60, Duration.ofHours(1));
    verifyNoMoreInteractions(limits);
  }

  @Test
  void coordinatesAndAccuracyMustBeFiniteAndInRange() {
    double[] notNumbers = {Double.NaN, Double.POSITIVE_INFINITY, Double.NEGATIVE_INFINITY};
    for (double bad : notNumbers) {
      assertEquals("LOCATION_COORDINATES_INVALID", refused(request(bad, 1, 1, NOW)).code());
      assertEquals("LOCATION_COORDINATES_INVALID", refused(request(1, bad, 1, NOW)).code());
      assertEquals("LOCATION_ACCURACY_INVALID", refused(request(1, 1, bad, NOW)).code());
    }
    for (var bad : List.of(request(90.000001, 0, 1, NOW), request(-90.000001, 0, 1, NOW),
        request(0, 180.000001, 1, NOW), request(0, -180.000001, 1, NOW)))
      assertEquals("LOCATION_COORDINATES_INVALID", refused(bad).code());
    for (double bad : new double[] {0, -1, 10_000.01})
      assertEquals("LOCATION_ACCURACY_INVALID", refused(request(1, 1, bad, NOW)).code());
    nothingWasSaved();

    service.save(member, session, request(-90, -180, 0.01, NOW));
    service.save(member, session, request(90, 180, 10_000, NOW));
    var written = ArgumentCaptor.forClass(Location.class);
    verify(repository, times(2)).saveIfNewer(written.capture());
    assertEquals(1, written.getAllValues().getFirst().accuracyMeters(), "never zero");
  }

  @Test
  void theChangeLimitAnswersWhenToTryAgain() {
    when(limits.reserve(eq(changes), anyInt(), any())).thenReturn(1234L);
    var failure = refused(request(1, 1, 1, NOW));
    assertEquals(Kind.RATE_LIMITED, failure.kind());
    assertEquals("RATE_LIMITED", failure.code());
    assertEquals(1234, failure.retryAfterSeconds());
    verify(repository, never()).saveIfNewer(any());
  }

  @Test
  void beyondTheRequestLimitASaveIsRefusedBeforeAnythingElse() {
    when(limits.reserve(eq(requests), anyInt(), any())).thenReturn(99L);
    var failure = refused(request(1, 1, 1, NOW));
    assertEquals("RATE_LIMITED", failure.code());
    assertEquals(99, failure.retryAfterSeconds());
    verifyNoInteractions(repository, members, actors);
  }

  @Test
  void anAccountWithoutAMembershipWritesNothing() {
    when(members.hold(member)).thenReturn(false);
    assertEquals("MEMBER_NOT_FOUND", refused(request(1, 1, 1, NOW)).code());
    assertEquals("MEMBER_NOT_FOUND",
        assertThrows(DomainException.class, () -> service.delete(member, session)).code());
    verifyNoInteractions(repository);
  }

  /** A deleted account has no usable session. */
  @Test
  void aRefusedSessionReadsWritesAndRemovesNothing() {
    doThrow(new IllegalStateException("refused")).when(actors).requireRole(member, session, "MEMBER");
    assertThrows(IllegalStateException.class, () -> service.read(member, session));
    assertThrows(IllegalStateException.class, () -> save(NOW));
    assertThrows(IllegalStateException.class, () -> service.delete(member, session));
    verifyNoInteractions(repository);
  }

  @Test
  void readingAnswersWhenTheLocationWasSavedOrNothing() {
    assertNull(service.read(member, session).location());
    when(repository.find(member)).thenReturn(Optional.of(stored));
    assertEquals(new SavedLocationView(12, stored.capturedAt(), stored.savedAt()),
        service.read(member, session).location());
  }

  @Test
  void aRemovalRemembersWhenAndCountsAfterwards() {
    service.delete(member, session);

    var order = inOrder(members, actors, repository, limits);
    order.verify(members).hold(member);
    order.verify(actors).requireRole(member, session, "MEMBER");
    order.verify(repository).recordWithdrawal(member, NOW);
    order.verify(repository).delete(member);
    order.verify(limits).reserve(requests, 60, Duration.ofHours(1));
  }

  @Test
  void removingCanBeRepeatedAndIsNeverRefused() {
    when(limits.reserve(any(), anyInt(), any())).thenReturn(3600L);
    service.delete(member, session);
    service.delete(member, session);
    verify(repository, times(2)).delete(member);
    verify(repository, times(2)).recordWithdrawal(member, NOW);
    verify(limits, never()).reserve(eq(changes), anyInt(), any());
  }

  @Test
  void nothingPrintsACoordinate() {
    var location = Location.measured(member, 33.5138, 36.2765, 7, NOW, NOW);
    for (Object printed : List.of(location, request(33.5138, 36.2765, 7, NOW))) {
      assertFalse(printed.toString().contains("33.5"), printed.toString());
      assertFalse(printed.toString().contains("36.2"), printed.toString());
    }
  }
}
