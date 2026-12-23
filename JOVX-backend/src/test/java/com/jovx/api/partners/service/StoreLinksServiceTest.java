package com.jovx.api.partners.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.dto.PartnerDtos.StoreRequest;
import com.jovx.api.partners.model.PartnerModels.*;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.security.api.*;
import java.math.BigDecimal;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** The store's Instagram, Facebook and website links through the owner's and administration's store routes. */
class StoreLinksServiceTest {
  private final PartnerRepository repository = mock(PartnerRepository.class);
  private final AdministrationAccess admin = mock(AdministrationAccess.class);
  private final ImageStore images = mock(ImageStore.class);
  private final PartnerManagementService service = new PartnerManagementService(repository,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), admin, mock(ActorAccess.class),
      mock(AccountDirectory.class), mock(PartnerAccountProvisioning.class),
      Clock.fixed(Instant.parse("2026-12-23T09:00:00Z"), ZoneOffset.UTC), mock(ApplicationEventPublisher.class), images);
  private final UUID actor = UUID.randomUUID(), session = UUID.randomUUID(), partner = UUID.randomUUID(),
      store = UUID.randomUUID(), category = UUID.randomUUID(), city = UUID.randomUUID(), address = UUID.randomUUID();

  private StoreLinksServiceTest() {
    var owner = new Owner(partner, UUID.randomUUID(), "ACTIVE", BigDecimal.TEN, null, null, null, null);
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner));
    when(repository.lockStore(store, partner)).thenReturn(Optional.of("ACTIVE"));
    when(repository.storeCategory(store)).thenReturn(Optional.of(category));
    when(repository.categoryExists(category)).thenReturn(true);
    when(repository.addressBelongsToCity(address, city)).thenReturn(true);
  }

  private StoreRequest request(String instagram, String facebook, String website) {
    return new StoreRequest("متجر", category, city, address, null, null, null, null, null, instagram, facebook, website);
  }

  private StoreData written() {
    var data = ArgumentCaptor.forClass(StoreData.class);
    verify(repository).updateStore(eq(store), data.capture());
    return data.getValue();
  }

  private static <T> T eq(T value) {
    return org.mockito.ArgumentMatchers.eq(value);
  }

  @Test
  void linksAreTrimmedAndPassedOnAndAbsentOnesAreLeftAlone() {
    service.adminEditStore(actor, session, partner, store, request("  https://instagram.com/jovx ", null, ""));
    var data = written();
    assertEquals("https://instagram.com/jovx", data.instagramUrl());
    assertNull(data.facebookUrl()); // not sent: the repository keeps the stored link
    assertEquals("", data.websiteUrl()); // empty: the repository clears it
    verify(admin).require(actor, session, "partner.store.manage");
  }

  @Test
  void eachLinkHasItsOwnErrorCodeAndNothingIsWritten() {
    var cases = Map.of(
        request("https://facebook.com/x", null, null), "INVALID_INSTAGRAM_URL",
        request(null, "https://instagram.com/x", null), "INVALID_FACEBOOK_URL",
        request(null, null, "http://localhost:8080"), "INVALID_WEBSITE_URL",
        request(null, null, "https://u:p@shop.com"), "INVALID_WEBSITE_URL");
    cases.forEach((request, code) -> {
      var failure = assertThrows(DomainException.class, () -> service.adminEditStore(actor, session, partner, store, request));
      assertEquals(code, failure.code());
      assertEquals(DomainException.Kind.INVALID, failure.kind());
    });
    verify(repository, never()).updateStore(any(), any());
    verify(repository, never()).audit(any(), any(), any(), any());
  }

  @Test
  void aNewStoreTakesTheSameLinks() {
    when(repository.categoryChoosable(category)).thenReturn(true);
    service.adminAddStore(actor, session, partner, request("https://www.instagram.com/a", "https://fb.me/a", "https://a.com"));
    var data = ArgumentCaptor.forClass(StoreData.class);
    verify(repository).insertStore(any(), eq(partner), data.capture(), any(), any());
    assertEquals("https://fb.me/a", data.getValue().facebookUrl());
    assertThrows(DomainException.class,
        () -> service.adminAddStore(actor, session, partner, request(null, null, "https://127.0.0.1")));
  }

  @Test
  void theStoreDetailTurnsLogoKeysIntoUrls() {
    when(images.publicUrl(any())).thenAnswer(i -> "https://cdn.test/" + i.getArgument(0));
    var detail = new StoreDetail(store, "n", category, "c", city, "c", address, "a", null, null, null, null, null,
        "store-logos/a/1.jpg", "store-logos/a/2.jpg", "PENDING", null, null, null, null, "ACTIVE", List.of());
    var resolved = detail.withLogos("https://cdn.test/x", null);
    assertEquals("https://cdn.test/x", resolved.logoUrl());
    assertNull(resolved.pendingLogoUrl());
    assertEquals("PENDING", resolved.logoReviewStatus());
  }
}
