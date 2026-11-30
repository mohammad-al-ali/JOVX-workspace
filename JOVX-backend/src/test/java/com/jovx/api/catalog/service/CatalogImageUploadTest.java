package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class CatalogImageUploadTest {
  private final CatalogRepository repository = mock(CatalogRepository.class);
  private final ImageStore images = mock(ImageStore.class);
  private final ImageProcessor processor = mock(ImageProcessor.class);
  private final CatalogService service = new CatalogService(repository, mock(PartnerLookup.class),
      mock(ActorAccess.class), images, processor, new TransactionTemplate(mock(PlatformTransactionManager.class)),
      Clock.systemUTC(), mock(TopDiscountCache.class));

  @Test
  void aCallerWithoutTheProductNeverReachesTheSharedProcessor() {
    when(images.configured()).thenReturn(true);
    var refused = assertThrows(DomainException.class,
        () -> service.addImage(UUID.randomUUID(), UUID.randomUUID(), "PARTNER", UUID.randomUUID(), new byte[] {1}));
    assertEquals("PRODUCT_NOT_FOUND", refused.code());
    verifyNoInteractions(processor);
    verify(images, never()).put(any(), any(), any());
  }

  @Test
  void aSecondProductUploadOfTheSameAccountIsRefusedWhileOneRuns() {
    when(images.configured()).thenReturn(true);
    var partners = mock(PartnerLookup.class);
    var actor = UUID.randomUUID();
    var session = UUID.randomUUID();
    var product = UUID.randomUUID();
    var meanwhile = new java.util.ArrayList<String>();
    var holder = new CatalogService[1];
    java.util.function.Function<UUID, String> attempt = account -> assertThrows(DomainException.class,
        () -> holder[0].addImage(account, session, "PARTNER", product, new byte[] {1})).code();
    when(repository.product(product)).thenAnswer(i -> {
      if (meanwhile.isEmpty()) {
        meanwhile.add("running");
        meanwhile.add(attempt.apply(actor));
        meanwhile.add(attempt.apply(UUID.randomUUID()));
      }
      return java.util.Optional.empty();
    });
    holder[0] = new CatalogService(repository, partners, mock(ActorAccess.class), images, processor,
        new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.systemUTC(), mock(TopDiscountCache.class));

    assertEquals("PRODUCT_NOT_FOUND", attempt.apply(actor));
    assertEquals(java.util.List.of("running", "IMAGE_UPLOAD_IN_PROGRESS", "PRODUCT_NOT_FOUND"), meanwhile,
        "only the same account waits its turn");
    assertEquals("PRODUCT_NOT_FOUND", attempt.apply(actor), "released after a failure");
  }

  private static <T> T any() {
    return org.mockito.ArgumentMatchers.any();
  }
}
