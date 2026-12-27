package com.jovx.api.ads.service;

import com.jovx.api.ads.model.PointsBannerModels.Audience;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.ads.dto.AdDtos.*;
import com.jovx.api.ads.model.AdModels.*;
import com.jovx.api.ads.repository.AdsRepository;
import com.jovx.api.catalog.api.ProductDirectory;
import com.jovx.api.catalog.api.ProductDirectory.ProductRef;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.security.api.AdministrationAccess;
import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.function.Executable;
import org.mockito.ArgumentCaptor;
import org.mockito.InOrder;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class AdAdministrationServiceTest {
  static final Instant NOW = Instant.parse("2026-12-04T10:00:00Z");
  final AdsRepository repository = mock(AdsRepository.class);
  final AdministrationAccess admin = mock(AdministrationAccess.class);
  final PartnerLookup partners = mock(PartnerLookup.class);
  final ProductDirectory products = mock(ProductDirectory.class);
  final ImageStore images = mock(ImageStore.class);
  final ObjectDeletions deletions = mock(ObjectDeletions.class);
  final AdAdministrationService service = new AdAdministrationService(repository, admin, partners, products, images,
      new ImageProcessor(), deletions, new TransactionTemplate(mock(PlatformTransactionManager.class)),
      Clock.fixed(NOW, ZoneOffset.UTC));
  final UUID actor = UUID.randomUUID(), session = UUID.randomUUID();
  final Map<UUID, Campaign> stored = new HashMap<>();

  static void fails(Kind kind, String code, Executable call) {
    var e = assertThrows(DomainException.class, call);
    assertEquals(kind, e.kind());
    assertEquals(code, e.code());
  }

  @BeforeEach
  void anInMemoryTable() {
    when(images.publicUrl(any())).thenAnswer(i -> "/api/v1/public/images/" + i.getArgument(0));
    when(images.configured()).thenReturn(true);
    doAnswer(i -> {
      Campaign c = i.getArgument(0);
      stored.put(c.id(), c);
      return null;
    }).when(repository).insert(any());
    when(repository.campaign(any())).thenAnswer(i -> Optional.ofNullable(stored.get(i.<UUID>getArgument(0))));
    when(repository.lock(any())).thenAnswer(i -> Optional.ofNullable(stored.get(i.<UUID>getArgument(0))));
    when(repository.byRequest(any())).thenAnswer(i -> stored.values().stream()
        .filter(c -> c.requestId().equals(i.getArgument(0))).findFirst());
    doAnswer(i -> {
      UUID id = i.getArgument(0);
      CampaignStatus status = i.getArgument(1);
      var c = stored.get(id);
      stored.put(id, new Campaign(c.id(), c.requestId(), c.title(), c.subtitle(), c.imageKey(), c.destinationType(),
          c.destinationId(), c.startsAt(), c.endsAt(), c.priority(), status, c.placements(), c.createdBy(), c.createdAt(),
          i.getArgument(2)));
      return null;
    }).when(repository).setStatus(any(), any(), any());
    doAnswer(i -> {
      UUID id = i.getArgument(0);
      var c = stored.get(id);
      stored.put(id, new Campaign(c.id(), c.requestId(), c.title(), c.subtitle(), i.getArgument(1), c.destinationType(),
          c.destinationId(), c.startsAt(), c.endsAt(), c.priority(), c.status(), c.placements(), c.createdBy(),
          c.createdAt(), i.getArgument(2)));
      return null;
    }).when(repository).setImage(any(), any(), any());
  }

  CreateAdCampaignRequest request(String type, UUID destination, List<String> placements) {
    return new CreateAdCampaignRequest(UUID.randomUUID(), "  خصم الشتاء  ", " ", type, destination, placements,
        NOW.minusSeconds(60), NOW.plus(Duration.ofDays(30)), 70);
  }

  AdCampaignView created() {
    return service.create(actor, session, request("NONE", null, List.of("HOME_TOP", "STORE_TOP", "HOME_TOP")));
  }

  @Test
  void creationChecksThePermissionFirstThenStoresTrimmedTextAndAudits() {
    var view = created();
    InOrder order = inOrder(admin, repository);
    order.verify(admin).require(actor, session, "ads.manage");
    order.verify(repository).insert(any());
    order.verify(repository).audit(view.id(), null, actor, "CAMPAIGN_CREATED", NOW);
    assertEquals("خصم الشتاء", view.title());
    assertNull(view.subtitle(), "a blank subtitle is none");
    assertEquals(List.of("HOME_TOP", "STORE_TOP"), view.placements());
    assertEquals("ACTIVE", view.status());
    assertFalse(view.inForce(), "not shown before its image is uploaded");
    assertNull(view.imageUrl());
    assertEquals(actor, view.createdBy());
  }

  @Test
  void aRetriedCreationReturnsTheSameCampaign() {
    var r = request("NONE", null, List.of("HOME_TOP"));
    var first = service.create(actor, session, r);
    var again = service.create(actor, session, r);
    assertEquals(first.id(), again.id());
    verify(repository, times(1)).insert(any());
  }

  @Test
  void withoutThePermissionNothingIsReadOrWritten() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(admin).require(actor, session, "ads.manage");
    fails(Kind.FORBIDDEN, "FORBIDDEN", this::created);
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.placements(actor, session));
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.setPlacement(actor, session, "HOME_TOP", false, null));
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.stats(actor, session, UUID.randomUUID(), null, null));
    verifyNoInteractions(repository);
  }

  @Test
  void invalidCampaignsAreRefusedWithTheirCodes() {
    var partner = UUID.randomUUID();
    var product = UUID.randomUUID();
    when(partners.byId(partner)).thenReturn(Optional.of(
        new PartnerRef(partner, "TERMINATED", "x", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(products.product(product)).thenReturn(Optional.empty());
    var start = NOW.minusSeconds(60);
    var end = NOW.plus(Duration.ofDays(30));
    record Case(String code, Kind kind, CreateAdCampaignRequest request) {}
    var cases = List.of(
        new Case("INVALID_AD_TITLE", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), " ", null, "NONE", null,
            List.of("HOME_TOP"), start, end, 1)),
        new Case("INVALID_AD_TITLE", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "x".repeat(81), null,
            "NONE", null, List.of("HOME_TOP"), start, end, 1)),
        new Case("INVALID_AD_TITLE", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "a\nb", null, "NONE",
            null, List.of("HOME_TOP"), start, end, 1)),
        new Case("INVALID_AD_SUBTITLE", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", "s".repeat(161),
            "NONE", null, List.of("HOME_TOP"), start, end, 1)),
        new Case("INVALID_AD_DESTINATION", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null, "URL",
            null, List.of("HOME_TOP"), start, end, 1)),
        new Case("INVALID_AD_DESTINATION", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null, "NONE",
            partner, List.of("HOME_TOP"), start, end, 1)),
        new Case("INVALID_AD_DESTINATION", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null,
            "PARTNER", null, List.of("HOME_TOP"), start, end, 1)),
        new Case("AD_DESTINATION_NOT_FOUND", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null,
            "PARTNER", UUID.randomUUID(), List.of("HOME_TOP"), start, end, 1)),
        new Case("AD_PARTNER_TERMINATED", Kind.CONFLICT, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null,
            "PARTNER", partner, List.of("HOME_TOP"), start, end, 1)),
        new Case("AD_DESTINATION_NOT_FOUND", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null,
            "PRODUCT", product, List.of("HOME_TOP"), start, end, 1)),
        new Case("INVALID_PLACEMENT", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null, "NONE", null,
            List.of("HOME_TOP", "CITY"), start, end, 1)),
        new Case("INVALID_PLACEMENT", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null, "NONE", null,
            List.of(), start, end, 1)),
        new Case("INVALID_AD_WINDOW", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null, "NONE", null,
            List.of("HOME_TOP"), end, start, 1)),
        new Case("AD_WINDOW_TOO_LONG", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null, "NONE",
            null, List.of("HOME_TOP"), start, start.plus(Duration.ofDays(367)), 1)),
        new Case("AD_WINDOW_ENDED", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null, "NONE", null,
            List.of("HOME_TOP"), NOW.minusSeconds(100), NOW.minusSeconds(1), 1)),
        new Case("INVALID_AD_PRIORITY", Kind.INVALID, new CreateAdCampaignRequest(UUID.randomUUID(), "t", null, "NONE",
            null, List.of("HOME_TOP"), start, end, 101)));
    for (var c : cases) fails(c.kind(), c.code(), () -> service.create(actor, session, c.request()));
    verify(repository, never()).insert(any());
    verify(repository, never()).audit(any(), any(), any(), any(), any());
  }

  @Test
  void anExistingPartnerOrProductIsAValidDestination() {
    var partner = UUID.randomUUID();
    var product = UUID.randomUUID();
    when(partners.byId(partner)).thenReturn(Optional.of(
        new PartnerRef(partner, "SUSPENDED", "x", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(products.product(product)).thenReturn(Optional.of(new ProductRef(product, UUID.randomUUID(), false)));
    assertEquals(partner, service.create(actor, session, request("PARTNER", partner, List.of("HOME_TOP"))).destinationId());
    assertEquals(product, service.create(actor, session, request("PRODUCT", product, List.of("STORE_TOP"))).destinationId());
  }

  @Test
  void pauseResumeAndArchiveAreAuditedAndArchiveIsFinal() {
    var id = created().id();
    assertEquals("PAUSED", service.setStatus(actor, session, id, "PAUSED").status());
    assertEquals("PAUSED", service.setStatus(actor, session, id, "PAUSED").status(), "no change, no audit");
    assertEquals("ACTIVE", service.setStatus(actor, session, id, "ACTIVE").status());
    assertEquals("ARCHIVED", service.setStatus(actor, session, id, "ARCHIVED").status());
    assertEquals("ARCHIVED", service.setStatus(actor, session, id, "ARCHIVED").status());
    fails(Kind.CONFLICT, "AD_CAMPAIGN_ARCHIVED", () -> service.setStatus(actor, session, id, "ACTIVE"));
    fails(Kind.CONFLICT, "AD_CAMPAIGN_ARCHIVED", () -> service.update(actor, session, id, new UpdateAdCampaignRequest(
        "t", null, "NONE", null, List.of("HOME_TOP"), NOW, NOW.plusSeconds(60), 5)));
    fails(Kind.INVALID, "INVALID_AD_STATUS", () -> service.setStatus(actor, session, id, "DELETED"));
    fails(Kind.NOT_FOUND, "AD_CAMPAIGN_NOT_FOUND", () -> service.setStatus(actor, session, UUID.randomUUID(), "PAUSED"));
    verify(repository).audit(id, null, actor, "CAMPAIGN_PAUSED", NOW);
    verify(repository).audit(id, null, actor, "CAMPAIGN_RESUMED", NOW);
    verify(repository).audit(id, null, actor, "CAMPAIGN_ARCHIVED", NOW);
    verify(repository, times(3)).setStatus(eq(id), any(), any());
  }

  @Test
  void anEditReplacesTheFieldsAndIsAudited() {
    var id = created().id();
    var body = new UpdateAdCampaignRequest(" جديد ", "سطر", "NONE", null, List.of("PARTNERS_LIST"), NOW,
        NOW.plus(Duration.ofDays(2)), 3);
    service.update(actor, session, id, body);
    var draft = ArgumentCaptor.forClass(CampaignDraft.class);
    verify(repository).update(eq(id), draft.capture(), eq(NOW));
    assertEquals("جديد", draft.getValue().title());
    assertEquals("سطر", draft.getValue().subtitle());
    assertEquals(Set.of(Placement.PARTNERS_LIST), draft.getValue().placements());
    assertEquals(3, draft.getValue().priority());
    verify(repository).audit(id, null, actor, "CAMPAIGN_UPDATED", NOW);
  }

  @Test
  void aPlaceSwitchIsIdempotentAndAudited() {
    when(repository.lockPlacement(Placement.STORE_TOP)).thenReturn(Optional.of(true), Optional.of(false));
    when(repository.placements(NOW)).thenReturn(List.of(new PlacementState(Placement.STORE_TOP, false, Audience.ALL, NOW, 2)));
    var view = service.setPlacement(actor, session, "STORE_TOP", false, null);
    assertEquals("STORE_TOP", view.code());
    assertFalse(view.enabled());
    assertEquals(2, view.campaignsInForce());
    service.setPlacement(actor, session, "STORE_TOP", false, null);
    verify(repository, times(1)).setPlacement(Placement.STORE_TOP, false, actor, NOW);
    verify(repository, times(1)).audit(null, Placement.STORE_TOP, actor, "PLACEMENT_DISABLED", NOW);
    fails(Kind.INVALID, "INVALID_PLACEMENT", () -> service.setPlacement(actor, session, "CITY_TOP", true, null));
  }

  @Test
  void onlyThePointsPlaceMayBeNarrowedAndTheChoiceIsAudited() {
    when(repository.lockPlacement(any())).thenReturn(Optional.of(true));
    when(repository.audience(Placement.POINTS_TOP)).thenReturn(Optional.of(Audience.ALL), Optional.of(Audience.FAMILY));
    when(repository.placements(NOW))
        .thenReturn(List.of(new PlacementState(Placement.POINTS_TOP, true, Audience.FAMILY, NOW, 0)));
    assertEquals("FAMILY", service.setPlacement(actor, session, "POINTS_TOP", true, "FAMILY").audience());
    service.setPlacement(actor, session, "POINTS_TOP", true, "FAMILY");
    verify(repository, times(1)).setAudience(Placement.POINTS_TOP, Audience.FAMILY, actor, NOW);
    verify(repository, times(1)).audit(null, Placement.POINTS_TOP, actor, "PLACEMENT_AUDIENCE_FAMILY", NOW);
    fails(Kind.INVALID, "INVALID_AD_AUDIENCE",
        () -> service.setPlacement(actor, session, "HOME_TOP", true, "HOLDER"));
    fails(Kind.INVALID, "INVALID_AD_AUDIENCE",
        () -> service.setPlacement(actor, session, "POINTS_TOP", true, "GUEST"));
    verify(repository, times(1)).setAudience(any(), any(), any(), any());
  }

  @Test
  void listFiltersAndPagingAreChecked() {
    when(repository.page(any(), any(), anyInt(), anyInt())).thenReturn(new CampaignPage(List.of(), 0));
    var page = service.list(actor, session, "PAUSED", "HOME_TOP", 5, 10);
    verify(repository).page(CampaignStatus.PAUSED, Placement.HOME_TOP, 5, 10);
    assertEquals(5, page.offset());
    assertEquals(10, page.limit());
    service.list(actor, session, null, "", null, null);
    verify(repository).page(null, null, 0, 20);
    fails(Kind.INVALID, "INVALID_AD_STATUS", () -> service.list(actor, session, "OLD", null, null, null));
    fails(Kind.INVALID, "INVALID_PLACEMENT", () -> service.list(actor, session, null, "TOP", null, null));
    fails(Kind.INVALID, "INVALID_QUERY", () -> service.list(actor, session, null, null, -1, null));
    fails(Kind.INVALID, "INVALID_QUERY", () -> service.list(actor, session, null, null, null, 101));
  }

  @Test
  void statsSumPerPlaceAndDefaultToTheLast30DamascusDays() {
    var id = created().id();
    var today = LocalDate.of(2026, 12, 4);
    when(repository.counts(id, today.minusDays(29), today)).thenReturn(List.of(
        new DailyCount(today.minusDays(1), Placement.HOME_TOP, 10, 2),
        new DailyCount(today, Placement.HOME_TOP, 5, 1),
        new DailyCount(today, Placement.STORE_TOP, 7, 0)));
    var stats = service.stats(actor, session, id, null, null);
    assertEquals(today.minusDays(29), stats.from());
    assertEquals(today, stats.to());
    assertEquals(22, stats.views());
    assertEquals(3, stats.clicks());
    assertEquals(List.of(new AdPlacementCount("HOME_TOP", 15, 3), new AdPlacementCount("STORE_TOP", 7, 0)),
        stats.placements());
    assertEquals(3, stats.days().size());
    fails(Kind.INVALID, "INVALID_DATE_RANGE", () -> service.stats(actor, session, id, "2026-12-05", "2026-12-04"));
    fails(Kind.INVALID, "INVALID_DATE_RANGE", () -> service.stats(actor, session, id, "2025-01-01", "2026-12-04"));
    fails(Kind.INVALID, "INVALID_DATE_RANGE", () -> service.stats(actor, session, id, "yesterday", null));
    fails(Kind.NOT_FOUND, "AD_CAMPAIGN_NOT_FOUND", () -> service.stats(actor, session, UUID.randomUUID(), null, null));
  }

  static byte[] png() throws Exception {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new java.awt.image.BufferedImage(40, 20, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  @Test
  void aNewImageReplacesTheOldOneWhichIsScheduledForRemoval() throws Exception {
    var id = created().id();
    var first = service.uploadImage(actor, session, id, png());
    assertTrue(first.imageUrl().startsWith("/api/v1/public/images/ads/" + id + "/"));
    assertTrue(first.inForce(), "with its image the campaign is in force");
    String firstKey = stored.get(id).imageKey();
    service.uploadImage(actor, session, id, png());
    String secondKey = stored.get(id).imageKey();
    assertNotEquals(firstKey, secondKey);
    verify(images).put(eq(firstKey), any(), eq("image/jpeg"));
    verify(deletions).schedule(firstKey, NOW);
    verify(deletions).deleteNow(firstKey);
    verify(repository, times(2)).audit(id, null, actor, "CAMPAIGN_IMAGE_CHANGED", NOW);
  }

  @Test
  void imagesAreRefusedForBadFilesArchivedCampaignsAndMissingStorage() throws Exception {
    var id = created().id();
    fails(Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED", () -> service.uploadImage(actor, session, id, "<html>".getBytes()));
    service.setStatus(actor, session, id, "ARCHIVED");
    fails(Kind.CONFLICT, "AD_CAMPAIGN_ARCHIVED", () -> service.uploadImage(actor, session, id, png()));
    fails(Kind.NOT_FOUND, "AD_CAMPAIGN_NOT_FOUND", () -> service.uploadImage(actor, session, UUID.randomUUID(), png()));
    verify(images, never()).put(any(), any(), any());
    when(images.configured()).thenReturn(false);
    fails(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED", () -> service.uploadImage(actor, session, id, png()));
  }

  @Test
  void aStorageFailureLeavesTheCampaignUnchanged() throws Exception {
    var id = created().id();
    doThrow(new IllegalStateException("down")).when(images).put(any(), any(), any());
    fails(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED", () -> service.uploadImage(actor, session, id, png()));
    assertNull(stored.get(id).imageKey());
    verify(deletions).deleteNow(startsWith("ads/" + id + "/"));
  }
}
