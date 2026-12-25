package com.jovx.api.ads.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.ads.dto.PointsBannerDtos.*;
import com.jovx.api.ads.model.PointsBannerModels.Audience;
import com.jovx.api.ads.model.PointsBannerModels.PointsBanner;
import com.jovx.api.ads.repository.PointsBannerRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.security.api.AdministrationAccess;
import java.io.ByteArrayOutputStream;
import java.time.*;
import java.util.UUID;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.function.Executable;
import org.mockito.InOrder;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class PointsBannerServiceTest {
  static final Instant NOW = Instant.parse("2026-12-20T10:00:00Z");
  final PointsBannerRepository repository = mock(PointsBannerRepository.class);
  final AdministrationAccess admin = mock(AdministrationAccess.class);
  final ImageStore images = mock(ImageStore.class);
  final ObjectDeletions deletions = mock(ObjectDeletions.class);
  final PointsBannerService service = new PointsBannerService(repository, admin, images, new ImageProcessor(),
      deletions, new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  final UUID actor = UUID.randomUUID(), session = UUID.randomUUID();
  PointsBanner stored = new PointsBanner("", "", null, false, Audience.ALL, NOW.minusSeconds(60), null);

  static void fails(Kind kind, String code, Executable call) {
    var e = assertThrows(DomainException.class, call);
    assertEquals(kind, e.kind());
    assertEquals(code, e.code());
  }

  static byte[] png() throws Exception {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new java.awt.image.BufferedImage(60, 20, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  @BeforeEach
  void anInMemoryRow() {
    when(images.publicUrl(any())).thenAnswer(i -> "/api/v1/public/images/" + i.getArgument(0));
    when(images.configured()).thenReturn(true);
    when(repository.find()).thenAnswer(i -> stored);
    when(repository.lock()).thenAnswer(i -> stored);
    doAnswer(i -> {
      stored = new PointsBanner(i.getArgument(0), i.getArgument(1), stored.imageKey(), i.getArgument(2),
          i.getArgument(3), i.getArgument(5), i.getArgument(4));
      return null;
    }).when(repository).save(any(), any(), anyBoolean(), any(), any(), any());
    doAnswer(i -> {
      stored = new PointsBanner(stored.title(), stored.text(), i.getArgument(0), stored.enabled(), stored.audience(),
          i.getArgument(2), i.getArgument(1));
      return null;
    }).when(repository).setImage(any(), any(), any());
  }

  @Test
  void savingChecksThePermissionFirstStoresTrimmedTextAndAudits() {
    var view = service.save(actor, session, new SavePointsBannerRequest("  احصل على نقاطك  ", " اشترِ واجمع النقاط ", true, null));
    InOrder order = inOrder(admin, repository);
    order.verify(admin).require(actor, session, "ads.manage");
    order.verify(repository).save("احصل على نقاطك", "اشترِ واجمع النقاط", true, Audience.ALL, actor, NOW);
    order.verify(repository).audit(actor, "BANNER_SAVED_ON", NOW);
    assertEquals("احصل على نقاطك", view.title());
    assertTrue(view.visible());
    assertEquals(actor, view.updatedBy());
  }

  @Test
  void anEnabledBannerNeedsATitleAndATextButADisabledOneMayBeEmpty() {
    fails(Kind.INVALID, "INVALID_POINTS_BANNER", () -> service.save(actor, session, new SavePointsBannerRequest(" ", "نص", true, null)));
    fails(Kind.INVALID, "INVALID_POINTS_BANNER", () -> service.save(actor, session, new SavePointsBannerRequest("عنوان", null, true, null)));
    verifyNoInteractions(repository);
    var off = service.save(actor, session, new SavePointsBannerRequest("", "", false, null));
    assertFalse(off.enabled());
    assertFalse(off.visible());
    verify(repository).audit(actor, "BANNER_SAVED_OFF", NOW);
  }

  @Test
  void lengthsAreCheckedOnTrimmedTextOneLineOnly() {
    assertDoesNotThrow(() -> service.save(actor, session, new SavePointsBannerRequest(" " + "ع".repeat(60) + " ", "ن".repeat(140), true, null)));
    fails(Kind.INVALID, "INVALID_POINTS_BANNER_TITLE",
        () -> service.save(actor, session, new SavePointsBannerRequest("ع".repeat(61), "نص", true, null)));
    fails(Kind.INVALID, "INVALID_POINTS_BANNER_TEXT",
        () -> service.save(actor, session, new SavePointsBannerRequest("عنوان", "ن".repeat(141), true, null)));
    fails(Kind.INVALID, "INVALID_POINTS_BANNER_TEXT",
        () -> service.save(actor, session, new SavePointsBannerRequest("عنوان", "سطر\nثان", true, null)));
  }

  @Test
  void withoutThePermissionNothingIsReadOrWritten() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(admin).require(actor, session, "ads.manage");
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.read(actor, session));
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.save(actor, session, new SavePointsBannerRequest("a", "b", true, null)));
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.removeImage(actor, session));
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.uploadImage(actor, session, new byte[] {1}));
    verifyNoInteractions(repository);
    verify(images, never()).put(any(), any(), any());
  }

  @Test
  void membersSeeNothingUntilItIsWrittenAndOn() {
    assertFalse(service.forMembers(false).visible());
    service.save(actor, session, new SavePointsBannerRequest("عنوان", "نص", false, null));
    var off = service.forMembers(false);
    assertFalse(off.visible());
    assertNull(off.title());
    service.save(actor, session, new SavePointsBannerRequest("عنوان", "نص", true, null));
    var on = service.forMembers(false);
    assertTrue(on.visible());
    assertEquals("عنوان", on.title());
    assertEquals("نص", on.text());
    assertNull(on.imageUrl());
  }

  @Test
  void theAudienceDecidesWhoSeesItAndIsKeptWhenTheRequestLeavesItOut() {
    var view = service.save(actor, session, new SavePointsBannerRequest("عنوان", "نص", true, "FAMILY"));
    assertEquals("FAMILY", view.audience());
    assertTrue(service.forMembers(true).visible());
    var holder = service.forMembers(false);
    assertFalse(holder.visible());
    assertNull(holder.title(), "nothing is given to the one who must not see it");

    service.save(actor, session, new SavePointsBannerRequest("عنوان آخر", "نص", true, null));
    assertEquals(Audience.FAMILY, stored.audience(), "an older Admin app does not reset it");

    service.save(actor, session, new SavePointsBannerRequest("عنوان", "نص", true, "HOLDER"));
    assertFalse(service.forMembers(true).visible());
    assertTrue(service.forMembers(false).visible());

    service.save(actor, session, new SavePointsBannerRequest("عنوان", "نص", true, "ALL"));
    assertTrue(service.forMembers(true).visible());
    assertTrue(service.forMembers(false).visible());
    service.save(actor, session, new SavePointsBannerRequest("عنوان", "نص", false, "ALL"));
    assertFalse(service.forMembers(true).visible());
    assertFalse(service.forMembers(false).visible());

    for (String unknown : new String[] {"", "family", "NONE"})
      fails(Kind.INVALID, "INVALID_POINTS_BANNER_AUDIENCE",
          () -> service.save(actor, session, new SavePointsBannerRequest("عنوان", "نص", true, unknown)));
  }

  @Test
  void anImageIsStoredReplacedAndRemovedWithTheOldObjectScheduledForDeletion() throws Exception {
    var first = service.uploadImage(actor, session, png());
    verify(images).put(startsWith("ads/00000000-0000-0000-0000-00000000b001/"), any(), eq("image/jpeg"));
    assertTrue(first.imageUrl().startsWith("/api/v1/public/images/ads/00000000-0000-0000-0000-00000000b001/"));
    verify(deletions, never()).schedule(any(), any());
    String oldKey = stored.imageKey();

    var second = service.uploadImage(actor, session, png());
    assertNotEquals(first.imageUrl(), second.imageUrl());
    verify(deletions).schedule(oldKey, NOW);
    verify(deletions).deleteNow(oldKey);
    verify(repository, times(2)).audit(actor, "BANNER_IMAGE_CHANGED", NOW);

    String current = stored.imageKey();
    var removed = service.removeImage(actor, session);
    assertNull(removed.imageUrl());
    verify(deletions).schedule(current, NOW);
    verify(deletions).deleteNow(current);
    verify(repository).audit(actor, "BANNER_IMAGE_REMOVED", NOW);
    clearInvocations(repository);
    service.removeImage(actor, session);
    verify(repository, never()).audit(any(), any(), any());
  }

  @Test
  void aBadImageIsRefusedAndTheOldOneKept() throws Exception {
    service.uploadImage(actor, session, png());
    String kept = stored.imageKey();
    fails(Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED", () -> service.uploadImage(actor, session, "not an image".getBytes()));
    assertEquals(kept, stored.imageKey());
    verify(images, times(1)).put(any(), any(), any());
    when(images.configured()).thenReturn(false);
    fails(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED", () -> service.uploadImage(actor, session, png()));
  }
}
