package com.jovx.api.ratings.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.ratings.dto.RatingDtos.*;
import com.jovx.api.ratings.model.RatingModels.*;
import com.jovx.api.ratings.repository.RatingRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AccountDirectory.AccountSummary;
import com.jovx.api.security.api.AdministrationAccess;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class RatingAdministrationServiceTest {
  private static final Instant NOW = Instant.parse("2026-12-04T09:00:00Z");
  private static final Instant EARLIER = NOW.minusSeconds(3600);
  private final RatingRepository repository = mock(RatingRepository.class);
  private final AdministrationAccess access = mock(AdministrationAccess.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final AccountDirectory directory = mock(AccountDirectory.class);
  private final RatingAdministrationService service = new RatingAdministrationService(repository, access, partners,
      directory, new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID admin = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID partner = UUID.randomUUID();
  private final UUID member = UUID.randomUUID();
  private final Rating visible = new Rating(UUID.randomUUID(), partner, member, 2, null, Status.VISIBLE, null, null,
      null, EARLIER, EARLIER);

  @BeforeEach
  void namesExist() {
    when(partners.byIds(any())).thenReturn(Map.of(partner,
        new PartnerRef(partner, "ACTIVE", "مطعم أحمد", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(directory.summaries(any())).thenReturn(Map.of(member,
        new AccountSummary(member, "سارة أحمد", "+963900000000", "ACTIVE", EARLIER)));
  }

  private static String code(org.junit.jupiter.api.function.Executable call) {
    return assertThrows(DomainException.class, call).code();
  }

  @Test
  void hidingRecordsWhoWhenAndWhyAndRepeatingItChangesNothing() {
    when(repository.lock(visible.id())).thenReturn(Optional.of(visible));

    var view = service.hide(admin, session, visible.id(), new HideRatingRequest("  ألفاظ مسيئة  "));

    var order = inOrder(access, repository);
    order.verify(access).require(admin, session, "partner.rating.manage");
    order.verify(repository).lock(visible.id());
    order.verify(repository).update(visible.hide("ألفاظ مسيئة", admin, NOW));
    order.verify(repository).moderation(visible.id(), "HIDE", "ألفاظ مسيئة", admin, NOW);
    assertEquals(Status.HIDDEN, view.status());
    assertEquals("ألفاظ مسيئة", view.hiddenReason());
    assertEquals(admin, view.hiddenBy());
    assertEquals("مطعم أحمد", view.partnerName());
    assertEquals("سارة أحمد", view.memberName());

    clearInvocations(repository);
    var hidden = visible.hide("ألفاظ مسيئة", admin, NOW);
    when(repository.lock(visible.id())).thenReturn(Optional.of(hidden));
    var again = service.hide(admin, session, visible.id(), new HideRatingRequest("سبب آخر"));
    assertEquals("ألفاظ مسيئة", again.hiddenReason(), "the first reason stays");
    verify(repository, never()).update(any());
    verify(repository, never()).moderation(any(), any(), any(), any(), any());
  }

  @Test
  void restoringClearsTheHiddenFieldsAndIsRecordedWithoutAReason() {
    var hidden = visible.hide("سبب", admin, EARLIER);
    when(repository.lock(visible.id())).thenReturn(Optional.of(hidden));

    var view = service.restore(admin, session, visible.id());

    verify(repository).update(visible);
    verify(repository).moderation(visible.id(), "RESTORE", null, admin, NOW);
    assertEquals(Status.VISIBLE, view.status());
    assertNull(view.hiddenReason());
    assertNull(view.hiddenAt());

    clearInvocations(repository);
    when(repository.lock(visible.id())).thenReturn(Optional.of(visible));
    service.restore(admin, session, visible.id());
    verify(repository, never()).update(any());
  }

  @Test
  void anUnknownRatingAndABadReasonAreRefused() {
    var unknown = UUID.randomUUID();
    when(repository.lock(unknown)).thenReturn(Optional.empty());
    assertEquals("RATING_NOT_FOUND", code(() -> service.hide(admin, session, unknown, new HideRatingRequest("x"))));
    assertEquals("RATING_NOT_FOUND", code(() -> service.restore(admin, session, unknown)));
    assertEquals("INVALID_REQUEST", code(() -> service.hide(admin, session, unknown, new HideRatingRequest("a\nb"))));
  }

  @Test
  void theListFiltersAndPagesWithinTheBounds() {
    when(repository.all(partner, Status.HIDDEN, 30, 0)).thenReturn(List.of(new Listed(visible, null)));
    when(repository.countAll(partner, Status.HIDDEN)).thenReturn(31L);

    var page = service.list(admin, session, partner, "HIDDEN", null, 30);

    assertEquals(31, page.total());
    verify(partners, times(1)).byIds(List.of(partner));
    verify(partners, never()).byId(any());
    assertEquals(30, page.limit());
    assertEquals(1, page.items().size());
    for (String bad : List.of("VISIBLE ", "hidden", "ALL"))
      assertEquals("INVALID_QUERY", code(() -> service.list(admin, session, null, bad, null, null)));
    assertEquals("INVALID_QUERY", code(() -> service.list(admin, session, null, null, -1, null)));
    assertEquals("INVALID_QUERY", code(() -> service.list(admin, session, null, null, null, 51)));
    assertEquals("INVALID_QUERY", code(() -> service.list(admin, session, null, null, 10_001, null)));
  }

  @Test
  void creatingAnExistingLabelReturnsItSoARetryAddsNothing() {
    var existing = new Reason(UUID.randomUUID(), "النظافة", false, 50, EARLIER, EARLIER);
    when(repository.reasonByLabel("النظافة")).thenReturn(Optional.of(existing));

    var view = service.createReason(admin, session, new CreateRatingReasonRequest(" النظافة ", null));

    assertEquals(existing.id(), view.id());
    verify(repository).lockReasons();
    verify(repository, never()).insertReason(any(), anyInt(), any());
  }

  @Test
  void aNewReasonGoesAfterTheLastOneUnlessAnOrderIsGiven() {
    when(repository.reasonByLabel(any())).thenReturn(Optional.empty());
    when(repository.nextSortOrder()).thenReturn(80);
    when(repository.insertReason(any(), anyInt(), any())).thenAnswer(c ->
        new Reason(UUID.randomUUID(), c.getArgument(0), true, c.getArgument(1), NOW, NOW));

    assertEquals(80, service.createReason(admin, session, new CreateRatingReasonRequest("السعر", null)).sortOrder());
    assertEquals(5, service.createReason(admin, session, new CreateRatingReasonRequest("الموقع", 5)).sortOrder());
    assertEquals("INVALID_REQUEST", code(() -> service.createReason(admin, session,
        new CreateRatingReasonRequest("x".repeat(61), null))));
  }

  @Test
  void updatingStoresTheReasonAsSentAndRefusesATakenLabel() {
    var id = UUID.randomUUID();
    var stored = new Reason(id, "النظافة", true, 50, EARLIER, EARLIER);
    when(repository.lockReason(id)).thenReturn(Optional.of(stored));
    when(repository.reasonByLabel("النظافة")).thenReturn(Optional.of(stored));
    when(repository.reasonByLabel("أخرى")).thenReturn(Optional.of(new Reason(UUID.randomUUID(), "أخرى", true, 70, EARLIER, EARLIER)));

    var off = service.updateReason(admin, session, id, new UpdateRatingReasonRequest("النظافة", false, 15));
    assertFalse(off.active());
    verify(repository).updateReason(new Reason(id, "النظافة", false, 15, EARLIER, NOW));

    assertEquals("REASON_LABEL_TAKEN", code(() -> service.updateReason(admin, session, id,
        new UpdateRatingReasonRequest("أخرى", true, 50))));
    var unknown = UUID.randomUUID();
    when(repository.lockReason(unknown)).thenReturn(Optional.empty());
    assertEquals("REASON_NOT_FOUND", code(() -> service.updateReason(admin, session, unknown,
        new UpdateRatingReasonRequest("جديد", true, 50))));

    clearInvocations(repository);
    service.updateReason(admin, session, id, new UpdateRatingReasonRequest("النظافة", true, 50));
    verify(repository, never()).updateReason(any());
  }

  @Test
  void reorderingNeedsEveryReasonOnceAndNumbersThemInTens() {
    var a = new Reason(UUID.randomUUID(), "أ", true, 10, EARLIER, EARLIER);
    var b = new Reason(UUID.randomUUID(), "ب", false, 20, EARLIER, EARLIER);
    var c = new Reason(UUID.randomUUID(), "ج", true, 30, EARLIER, EARLIER);
    when(repository.reasons(false)).thenReturn(List.of(a, b, c));

    var result = service.reorderReasons(admin, session, new ReorderRatingReasonsRequest(List.of(c.id(), a.id(), b.id())));

    assertEquals(List.of(c.id(), a.id(), b.id()), result.stream().map(RatingReasonView::id).toList());
    assertEquals(List.of(10, 20, 30), result.stream().map(RatingReasonView::sortOrder).toList());
    verify(repository).updateReason(new Reason(c.id(), "ج", true, 10, EARLIER, NOW));
    verify(repository).updateReason(new Reason(a.id(), "أ", true, 20, EARLIER, NOW));
    verify(repository).updateReason(new Reason(b.id(), "ب", false, 30, EARLIER, NOW));

    for (var bad : List.of(List.of(a.id(), b.id()), List.of(a.id(), a.id(), b.id()),
        List.of(a.id(), b.id(), UUID.randomUUID())))
      assertEquals("INVALID_REQUEST", code(() -> service.reorderReasons(admin, session, new ReorderRatingReasonsRequest(bad))));
  }
}
