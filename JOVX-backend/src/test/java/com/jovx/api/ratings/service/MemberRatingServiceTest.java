package com.jovx.api.ratings.service;

import static com.jovx.api.common.i18n.TestTexts.reading;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.ratings.dto.RatingDtos.RateRequest;
import com.jovx.api.ratings.model.RatingModels.*;
import com.jovx.api.ratings.repository.RatingRepository;
import com.jovx.api.security.api.ActionLimits;
import com.jovx.api.security.api.ActorAccess;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class MemberRatingServiceTest {
  private static final Instant NOW = Instant.parse("2026-12-04T09:00:00Z");
  private static final Instant EARLIER = NOW.minusSeconds(3600);
  private final RatingRepository repository = mock(RatingRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final Notifier notifier = mock(Notifier.class);
  private final ActionLimits limits = mock(ActionLimits.class);
  private final MemberRatingService service = new MemberRatingService(repository, actors, partners, notifier, limits,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID partner = UUID.randomUUID();
  private final UUID owner = UUID.randomUUID();
  private final UUID service_ = UUID.randomUUID();
  private final Reason badService = new Reason(service_, "سوء الخدمة", true, 10, EARLIER, EARLIER);

  private static PartnerRef partner(UUID id, String status) {
    return new PartnerRef(id, status, "مطعم", BigDecimal.TEN, PartnerTier.REGULAR, null);
  }

  @BeforeEach
  void anActivePartnerWithAnOwner() {
    when(partners.byId(partner)).thenReturn(Optional.of(partner(partner, "ACTIVE")));
    when(partners.ownerAccount(partner)).thenReturn(Optional.of(owner));
    when(repository.reasonForShare(service_)).thenReturn(Optional.of(badService));
    when(repository.lockOwn(partner, member)).thenReturn(Optional.empty());
    when(repository.insert(any())).thenReturn(true);
  }

  private static String code(org.junit.jupiter.api.function.Executable call) {
    return assertThrows(DomainException.class, call).code();
  }

  private void nothingWritten() {
    verify(repository, never()).insert(any());
    verify(repository, never()).update(any());
    verifyNoInteractions(notifier);
  }

  @Test
  void aFirstRatingIsStoredVisibleAndTheOwnerIsNotifiedWithoutTheRatersName() {
    var view = service.rate(member, session, "MEMBER", partner, new RateRequest(2, service_));

    var order = inOrder(actors, repository, limits, notifier);
    order.verify(actors).requireRole(member, session, "MEMBER");
    order.verify(repository).lockOwn(partner, member);
    order.verify(repository).reasonForShare(service_);
    order.verify(limits).reserve("partner-rating:" + member, 20, Duration.ofHours(1));
    order.verify(repository).insert(argThat(r -> r.stars() == 2 && r.visible() && r.account().equals(member)
        && service_.equals(r.reasonId()) && r.createdAt().equals(NOW)));
    order.verify(notifier).notify(eq(owner), eq(Notifier.PARTNER_RATED), reading("تقييم جديد"),
        reading("قيّم أحد الأعضاء متجرك بـ 2 من 5 نجوم."), argThat(d -> d.get("stars").equals("2")
            && d.get("partnerId").equals(partner.toString())), eq(NOW));
    assertEquals(2, view.stars());
    assertEquals("سوء الخدمة", view.reasonLabel());
    assertFalse(view.hidden());
  }

  @Test
  void aFamilyAccountRatesOnItsOwn() {
    service.rate(member, session, "FAMILY_MEMBER", partner, new RateRequest(5, null));
    verify(actors).requireRole(member, session, "FAMILY_MEMBER");
    verify(repository).insert(argThat(r -> r.stars() == 5 && r.reasonId() == null));
  }

  @Test
  void anyOtherRoleIsRefusedBeforeAnythingIsRead() {
    for (String role : Arrays.asList("PARTNER", "ADMIN", null))
      assertEquals("FORBIDDEN", code(() -> service.rate(member, session, role, partner, new RateRequest(5, null))));
    verifyNoInteractions(actors);
    nothingWritten();
  }

  @Test
  void starsOutsideOneToFiveAndAMissingReasonAreRefused() {
    for (Integer bad : Arrays.asList(null, 0, 6))
      assertEquals("INVALID_STARS", code(() -> service.rate(member, session, "MEMBER", partner, new RateRequest(bad, service_))));
    for (int low = 1; low <= 3; low++) {
      int stars = low;
      assertEquals("REASON_REQUIRED", code(() -> service.rate(member, session, "MEMBER", partner, new RateRequest(stars, null))));
    }
    nothingWritten();
  }

  @Test
  void aReasonIsOptionalForFourOrFiveStarsAndMayBeGiven() {
    var view = service.rate(member, session, "MEMBER", partner, new RateRequest(4, service_));
    assertEquals(service_, view.reasonId());
  }

  @Test
  void anUnknownOrSwitchedOffReasonIsRefused() {
    var other = UUID.randomUUID();
    when(repository.reasonForShare(other)).thenReturn(Optional.empty());
    assertEquals("UNKNOWN_REASON", code(() -> service.rate(member, session, "MEMBER", partner, new RateRequest(1, other))));
    when(repository.reasonForShare(service_)).thenReturn(Optional.of(
        new Reason(service_, "سوء الخدمة", false, 10, EARLIER, EARLIER)));
    assertEquals("UNKNOWN_REASON", code(() -> service.rate(member, session, "MEMBER", partner, new RateRequest(1, service_))));
    nothingWritten();
  }

  @Test
  void anUnknownPartnerIsNotFoundAndAnInactiveOneCannotBeRated() {
    var unknown = UUID.randomUUID();
    when(partners.byId(unknown)).thenReturn(Optional.empty());
    assertEquals("PARTNER_NOT_FOUND", code(() -> service.rate(member, session, "MEMBER", unknown, new RateRequest(5, null))));
    for (String status : List.of("PENDING", "SUSPENDED", "TERMINATED")) {
      when(partners.byId(partner)).thenReturn(Optional.of(partner(partner, status)));
      assertEquals("PARTNER_NOT_FOUND", code(() -> service.rate(member, session, "MEMBER", partner, new RateRequest(5, null))),
          "never rated: like the public route");
      var stored = new Rating(UUID.randomUUID(), partner, member, 4, null, Status.VISIBLE, null, null, null, EARLIER, EARLIER);
      when(repository.lockOwn(partner, member)).thenReturn(Optional.of(stored));
      assertEquals("PARTNER_NOT_ACTIVE", code(() -> service.rate(member, session, "MEMBER", partner, new RateRequest(5, null))));
      when(repository.lockOwn(partner, member)).thenReturn(Optional.empty());
    }
    nothingWritten();
    verifyNoInteractions(limits);
  }

  @Test
  void theOwnRatingOfAnInactivePartnerIsStillReadableButWithoutOneItIsNotFound() {
    when(partners.byId(partner)).thenReturn(Optional.of(partner(partner, "SUSPENDED")));
    when(repository.own(partner, member)).thenReturn(Optional.empty());
    assertEquals("PARTNER_NOT_FOUND", code(() -> service.mine(member, session, "MEMBER", partner)));
    var stored = new Rating(UUID.randomUUID(), partner, member, 4, null, Status.VISIBLE, null, null, null, EARLIER, NOW);
    when(repository.own(partner, member)).thenReturn(Optional.of(new Listed(stored, null)));
    assertEquals(4, service.mine(member, session, "MEMBER", partner).stars());
  }

  @Test
  void aFloodOfChangesIsRefusedWithTheWaitAndWritesNothing() {
    when(limits.reserve(any(), anyInt(), any())).thenReturn(1200L);
    var refused = assertThrows(DomainException.class,
        () -> service.rate(member, session, "MEMBER", partner, new RateRequest(5, null)));
    assertEquals("RATE_LIMITED", refused.code());
    assertEquals(1200, refused.retryAfterSeconds());
    nothingWritten();
  }

  @Test
  void aConcurrentFirstRatingIsReadBackAndTreatedAsAChange() {
    var other = new Rating(UUID.randomUUID(), partner, member, 5, null, Status.VISIBLE, null, null, null, NOW, NOW);
    when(repository.insert(any())).thenReturn(false);
    when(repository.lockOwn(partner, member)).thenReturn(Optional.empty(), Optional.of(other));

    var view = service.rate(member, session, "MEMBER", partner, new RateRequest(5, null));
    assertEquals(5, view.stars());
    verify(repository, never()).update(any());
    verifyNoInteractions(notifier);

    when(repository.lockOwn(partner, member)).thenReturn(Optional.empty(), Optional.of(other));
    service.rate(member, session, "MEMBER", partner, new RateRequest(2, service_));
    verify(repository).update(other.edited(2, service_, NOW));
    verify(notifier).notify(eq(owner), eq(Notifier.PARTNER_RATED), reading("تعديل تقييم"), any(), any(), eq(NOW));
  }

  @Test
  void changedStarsUpdateTheRatingAndNotify() {
    var stored = new Rating(UUID.randomUUID(), partner, member, 5, null, Status.VISIBLE, null, null, null, EARLIER, EARLIER);
    when(repository.lockOwn(partner, member)).thenReturn(Optional.of(stored));

    var view = service.rate(member, session, "MEMBER", partner, new RateRequest(3, service_));

    verify(repository).update(stored.edited(3, service_, NOW));
    verify(repository, never()).insert(any());
    verify(notifier).notify(eq(owner), eq(Notifier.PARTNER_RATED), reading("تعديل تقييم"), any(), any(), eq(NOW));
    assertEquals(EARLIER, view.createdAt());
    assertEquals(NOW, view.updatedAt());
  }

  @Test
  void aChangedReasonAloneIsSavedWithoutNotifying() {
    var stored = new Rating(UUID.randomUUID(), partner, member, 4, null, Status.VISIBLE, null, null, null, EARLIER, EARLIER);
    when(repository.lockOwn(partner, member)).thenReturn(Optional.of(stored));

    service.rate(member, session, "MEMBER", partner, new RateRequest(4, service_));

    verify(repository).update(stored.edited(4, service_, NOW));
    verifyNoInteractions(notifier);
  }

  @Test
  void sendingTheStoredRatingAgainWritesAndNotifiesNothing() {
    var stored = new Rating(UUID.randomUUID(), partner, member, 2, service_, Status.VISIBLE, null, null, null, EARLIER, EARLIER);
    when(repository.lockOwn(partner, member)).thenReturn(Optional.of(stored));

    var view = service.rate(member, session, "MEMBER", partner, new RateRequest(2, service_));

    nothingWritten();
    verifyNoInteractions(limits);
    assertEquals(EARLIER, view.updatedAt());
  }

  @Test
  void aHiddenRatingStaysHiddenWhenChangedAndThePartnerIsNotTold() {
    var admin = UUID.randomUUID();
    var stored = new Rating(UUID.randomUUID(), partner, member, 5, null, Status.HIDDEN, "مسيء", admin, EARLIER, EARLIER,
        EARLIER);
    when(repository.lockOwn(partner, member)).thenReturn(Optional.of(stored));

    var view = service.rate(member, session, "MEMBER", partner, new RateRequest(1, service_));

    verify(repository).update(argThat(r -> r.status() == Status.HIDDEN && r.stars() == 1 && "مسيء".equals(r.hiddenReason())));
    verifyNoInteractions(notifier);
    assertTrue(view.hidden());
  }

  @Test
  void readingTheOwnRatingSaysNotFoundBeforeTheFirstOne() {
    when(repository.own(partner, member)).thenReturn(Optional.empty());
    assertEquals("RATING_NOT_FOUND", code(() -> service.mine(member, session, "MEMBER", partner)));
    var unknown = UUID.randomUUID();
    when(partners.byId(unknown)).thenReturn(Optional.empty());
    assertEquals("PARTNER_NOT_FOUND", code(() -> service.mine(member, session, "MEMBER", unknown)));

    var stored = new Rating(UUID.randomUUID(), partner, member, 4, service_, Status.VISIBLE, null, null, null, EARLIER, NOW);
    when(repository.own(partner, member)).thenReturn(Optional.of(new Listed(stored, "سوء الخدمة")));
    var view = service.mine(member, session, "FAMILY_MEMBER", partner);
    assertEquals(4, view.stars());
    assertEquals("سوء الخدمة", view.reasonLabel());
    verify(actors).requireRole(member, session, "FAMILY_MEMBER");
  }
}
