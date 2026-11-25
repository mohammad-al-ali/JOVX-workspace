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
      Clock.systemUTC());

  @Test
  void aCallerWithoutTheProductNeverReachesTheSharedProcessor() {
    when(images.configured()).thenReturn(true);
    var refused = assertThrows(DomainException.class,
        () -> service.addImage(UUID.randomUUID(), UUID.randomUUID(), "PARTNER", UUID.randomUUID(), new byte[] {1}));
    assertEquals("PRODUCT_NOT_FOUND", refused.code());
    verifyNoInteractions(processor);
    verify(images, never()).put(any(), any(), any());
  }

  private static <T> T any() {
    return org.mockito.ArgumentMatchers.any();
  }
}
