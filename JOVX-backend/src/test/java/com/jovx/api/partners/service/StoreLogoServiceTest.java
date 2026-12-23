package com.jovx.api.partners.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.partners.api.StoreLogoReviewed;
import org.springframework.context.ApplicationEventPublisher;
import com.jovx.api.partners.model.PartnerModels.Owner;
import com.jovx.api.partners.model.PartnerModels.StoreLogoState;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.AdministrationAccess;
import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** The store logo (owner decision 2026-12-23): submit, remove, approve and refuse. */
class StoreLogoServiceTest {
  private static final Instant NOW = Instant.parse("2026-12-23T09:00:00Z");
  private final PartnerRepository repository = mock(PartnerRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final AdministrationAccess admin = mock(AdministrationAccess.class);
  private final ImageStore images = mock(ImageStore.class);
  private final ObjectDeletions deletions = mock(ObjectDeletions.class);
  private final ApplicationEventPublisher notifier = mock(ApplicationEventPublisher.class);
  private final StoreLogoService service = new StoreLogoService(repository, actors, admin, images,
      new ImageProcessor(), deletions, notifier, new TransactionTemplate(mock(PlatformTransactionManager.class)),
      Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID actor = UUID.randomUUID(), session = UUID.randomUUID(), partner = UUID.randomUUID(),
      account = UUID.randomUUID(), store = UUID.randomUUID();

  private StoreLogoServiceTest() {
    when(images.configured()).thenReturn(true);
    when(images.publicUrl(anyString())).thenAnswer(i -> "https://cdn.test/" + i.getArgument(0));
    var owner = new Owner(partner, account, "ACTIVE", BigDecimal.TEN, null, null, null, null);
    when(repository.activeOwner(actor, true)).thenReturn(Optional.of(owner));
    when(repository.activeOwner(actor, false)).thenReturn(Optional.of(owner));
    when(repository.findOwner(partner)).thenReturn(Optional.of(owner));
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner));
  }

  private void stored(String logo, String pending, String status, String reason) {
    var state = new StoreLogoState(logo, pending, status, reason, "متجر", "ACTIVE");
    when(repository.lockStoreLogo(store, partner)).thenReturn(Optional.of(state));
  }

  private static byte[] png() {
    try {
      var out = new ByteArrayOutputStream();
      ImageIO.write(new java.awt.image.BufferedImage(40, 40, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
      return out.toByteArray();
    } catch (java.io.IOException e) {
      throw new IllegalStateException(e);
    }
  }

  private static String code(Runnable call) {
    return assertThrows(DomainException.class, call::run).code();
  }

  // ---- submit ----

  @Test
  void aNewLogoWaitsAndTheApprovedOneStaysPublic() {
    stored("store-logos/a/old.jpg", null, "APPROVED", null);
    var view = service.submit(actor, session, store, png());
    var key = ArgumentCaptor.forClass(String.class);
    verify(images).put(key.capture(), any(), eq("image/jpeg"));
    assertTrue(key.getValue().matches("store-logos/" + store + "/[0-9a-f-]{36}\\.jpg"));
    verify(repository).submitLogo(store, key.getValue(), NOW);
    verify(repository).audit(partner, actor, "STORE_LOGO_SUBMITTED", NOW);
    assertEquals("PENDING", view.logoReviewStatus());
    assertEquals("https://cdn.test/store-logos/a/old.jpg", view.logoUrl());
    assertEquals("https://cdn.test/" + key.getValue(), view.pendingLogoUrl());
    verify(repository, never()).setLogoState(any(), any(), any(), any(), any(), any());
    verifyNoInteractions(deletions, notifier);
  }

  @Test
  void aSecondSubmissionReplacesAndDeletesTheWaitingOne() {
    stored(null, "store-logos/a/waiting.jpg", "PENDING", null);
    var view = service.submit(actor, session, store, png());
    assertNull(view.logoUrl());
    var order = inOrder(deletions);
    order.verify(deletions).schedule("store-logos/a/waiting.jpg", NOW);
    order.verify(deletions).deleteNow("store-logos/a/waiting.jpg");
  }

  @Test
  void aRefusedUploadChangesNothingAndStoresNothing() {
    stored(null, null, "NONE", null);
    assertEquals("IMAGE_UNREADABLE", code(() -> service.submit(actor, session, store, Arrays.copyOf(png(), 40))));
    assertEquals("IMAGE_TOO_LARGE", code(() -> service.submit(actor, session, store, new byte[ImageProcessor.MAX_BYTES + 1])));
    verify(images, never()).put(any(), any(), any());
    verify(repository, never()).submitLogo(any(), any(), any());
  }

  @Test
  void aStoreOfAnotherPartnerIsNotFoundAndNothingIsStored() {
    when(repository.lockStoreLogo(store, partner)).thenReturn(Optional.empty());
    assertEquals("STORE_NOT_FOUND", code(() -> service.submit(actor, session, store, png())));
    verify(images, never()).put(any(), any(), any());
  }

  @Test
  void storageThatIsNotConfiguredOrFailingIsReported() {
    stored(null, null, "NONE", null);
    when(images.configured()).thenReturn(false);
    assertEquals("IMAGE_STORAGE_NOT_CONFIGURED", code(() -> service.submit(actor, session, store, png())));
    when(images.configured()).thenReturn(true);
    doThrow(new IllegalStateException("down")).when(images).put(any(), any(), any());
    var failure = assertThrows(DomainException.class, () -> service.submit(actor, session, store, png()));
    assertEquals("IMAGE_STORAGE_FAILED", failure.code());
    assertEquals(Kind.UPSTREAM_FAILED, failure.kind());
    verify(deletions).deleteNow(startsWith("store-logos/"));
    verify(repository, never()).submitLogo(any(), any(), any());
  }

  @Test
  void aRowRefusedUnderTheLockDeletesTheNewObject() {
    stored(null, null, "NONE", null);
    // The precheck passes, then the store is gone when the row is locked again.
    when(repository.lockStoreLogo(store, partner)).thenReturn(Optional.of(new StoreLogoState(null, null, "NONE", null,
        "متجر", "ACTIVE"))).thenReturn(Optional.empty());
    assertEquals("STORE_NOT_FOUND", code(() -> service.submit(actor, session, store, png())));
    verify(deletions).deleteNow(startsWith("store-logos/"));
  }

  @Test
  void onlyThePartnerRoleMaySubmitOrRemove() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(actors).requireRole(actor, session, "PARTNER");
    assertEquals("FORBIDDEN", code(() -> service.submit(actor, session, store, png())));
    assertEquals("FORBIDDEN", code(() -> service.remove(actor, session, store)));
    verify(images, never()).put(any(), any(), any());
    verifyNoInteractions(deletions);
  }

  // ---- remove ----

  @Test
  void removeTakesTheWaitingSubmissionFirstAndKeepsTheApprovedLogo() {
    stored("store-logos/a/old.jpg", "store-logos/a/new.jpg", "PENDING", null);
    var view = service.remove(actor, session, store);
    verify(repository).setLogoState(store, "store-logos/a/old.jpg", null, "NONE", null, NOW);
    verify(deletions).schedule("store-logos/a/new.jpg", NOW);
    verify(deletions).deleteNow("store-logos/a/new.jpg");
    assertEquals("https://cdn.test/store-logos/a/old.jpg", view.logoUrl());
    assertNull(view.pendingLogoUrl());
    assertEquals("NONE", view.logoReviewStatus());
  }

  @Test
  void removeThenDismissesARefusalAndOnlyThenTheApprovedLogo() {
    stored("store-logos/a/old.jpg", null, "REJECTED", "غير واضح");
    var view = service.remove(actor, session, store);
    verify(repository).setLogoState(store, "store-logos/a/old.jpg", null, "NONE", null, NOW);
    verify(repository).audit(partner, actor, "STORE_LOGO_REFUSAL_DISMISSED", NOW);
    verifyNoInteractions(deletions);
    assertNotNull(view.logoUrl());

    reset(repository, deletions);
    var owner = new Owner(partner, account, "ACTIVE", BigDecimal.TEN, null, null, null, null);
    when(repository.activeOwner(actor, true)).thenReturn(Optional.of(owner));
    stored("store-logos/a/old.jpg", null, "APPROVED", null);
    var gone = service.remove(actor, session, store);
    verify(repository).setLogoState(store, null, null, "NONE", null, NOW);
    verify(deletions).schedule("store-logos/a/old.jpg", NOW);
    verify(deletions).deleteNow("store-logos/a/old.jpg");
    assertNull(gone.logoUrl());
  }

  @Test
  void removeWithNothingToRemoveChangesNothing() {
    stored(null, null, "NONE", null);
    var view = service.remove(actor, session, store);
    verify(repository, never()).setLogoState(any(), any(), any(), any(), any(), any());
    verifyNoInteractions(deletions);
    assertEquals("NONE", view.logoReviewStatus());
  }

  // ---- administration ----

  @Test
  void approvingMakesTheWaitingLogoPublicDeletesTheOldOneAndNotifiesTheOwner() {
    stored("store-logos/a/old.jpg", "store-logos/a/new.jpg", "PENDING", null);
    var view = service.approve(actor, session, partner, store);
    var order = inOrder(admin, repository, deletions, notifier);
    order.verify(admin).require(actor, session, "partner.store.manage");
    order.verify(repository).setLogoState(store, "store-logos/a/new.jpg", null, "APPROVED", null, NOW);
    order.verify(repository).audit(partner, actor, "STORE_LOGO_APPROVED", NOW);
    order.verify(deletions).schedule("store-logos/a/old.jpg", NOW);
    order.verify(notifier).publishEvent(new StoreLogoReviewed(account, store, "متجر", true, null));
    order.verify(deletions).deleteNow("store-logos/a/old.jpg");
    assertEquals("https://cdn.test/store-logos/a/new.jpg", view.logoUrl());
    assertNull(view.pendingLogoUrl());
    assertEquals("APPROVED", view.logoReviewStatus());
  }

  @Test
  void aFirstLogoIsApprovedWithoutDeletingAnything() {
    stored(null, "store-logos/a/new.jpg", "PENDING", null);
    service.approve(actor, session, partner, store);
    verify(repository).setLogoState(store, "store-logos/a/new.jpg", null, "APPROVED", null, NOW);
    verifyNoInteractions(deletions);
  }

  @Test
  void approvingAgainAnswersTheSameStateAndNothingIsPending() {
    stored("store-logos/a/new.jpg", null, "APPROVED", null);
    assertEquals("APPROVED", service.approve(actor, session, partner, store).logoReviewStatus());
    verify(repository, never()).setLogoState(any(), any(), any(), any(), any(), any());
    verifyNoInteractions(notifier);
    for (var other : List.of(new String[] {"NONE", null}, new String[] {"REJECTED", "x"})) {
      stored(null, null, other[0], other[1]);
      assertEquals("LOGO_NOT_PENDING", code(() -> service.approve(actor, session, partner, store)));
    }
  }

  @Test
  void refusingKeepsTheApprovedLogoDeletesTheRefusedOneAndTellsTheOwnerWhy() {
    stored("store-logos/a/old.jpg", "store-logos/a/new.jpg", "PENDING", null);
    var view = service.reject(actor, session, partner, store, "  الصورة غير واضحة ");
    verify(repository).setLogoState(store, "store-logos/a/old.jpg", null, "REJECTED", "الصورة غير واضحة", NOW);
    verify(repository).audit(partner, actor, "STORE_LOGO_REJECTED", NOW);
    verify(deletions).schedule("store-logos/a/new.jpg", NOW);
    verify(deletions).deleteNow("store-logos/a/new.jpg");
    verify(notifier).publishEvent(new StoreLogoReviewed(account, store, "متجر", false, "الصورة غير واضحة"));
    assertEquals("REJECTED", view.logoReviewStatus());
    assertEquals("الصورة غير واضحة", view.logoReviewReason());
    assertEquals("https://cdn.test/store-logos/a/old.jpg", view.logoUrl());
    assertNull(view.pendingLogoUrl());
  }

  @Test
  void aReasonIsRequiredAndANonPendingStoreIsAConflict() {
    stored(null, "store-logos/a/new.jpg", "PENDING", null);
    for (String blank : Arrays.asList(null, "", "  "))
      assertEquals("REASON_REQUIRED", code(() -> service.reject(actor, session, partner, store, blank)));
    stored(null, null, "NONE", null);
    assertEquals("LOGO_NOT_PENDING", code(() -> service.reject(actor, session, partner, store, "x")));
    stored(null, null, "REJECTED", "same");
    assertEquals("REJECTED", service.reject(actor, session, partner, store, "same").logoReviewStatus());
    assertEquals("LOGO_NOT_PENDING", code(() -> service.reject(actor, session, partner, store, "different")));
    verify(repository, never()).setLogoState(any(), any(), any(), any(), any(), any());
  }

  @Test
  void administrationNeedsThePermissionAndTheStoreMustBelongToThePartner() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(admin).require(actor, session, "partner.store.manage");
    assertEquals("FORBIDDEN", code(() -> service.approve(actor, session, partner, store)));
    assertEquals("FORBIDDEN", code(() -> service.reject(actor, session, partner, store, "x")));
    verifyNoInteractions(repository, notifier, deletions);
  }

  @Test
  void anUnknownPartnerOrStoreIsNotFound() {
    doNothing().when(admin).require(any(), any(), any());
    when(repository.lockOwner(partner)).thenReturn(Optional.empty());
    assertEquals("PARTNER_NOT_FOUND", code(() -> service.approve(actor, session, partner, store)));
    var owner = new Owner(partner, account, "ACTIVE", BigDecimal.TEN, null, null, null, null);
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner));
    when(repository.lockStoreLogo(store, partner)).thenReturn(Optional.empty());
    assertEquals("STORE_NOT_FOUND", code(() -> service.reject(actor, session, partner, store, "x")));
  }
}
