package com.jovx.api.common.storage;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import java.util.function.Consumer;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.model.PutObjectRequest;

class S3ImageStoreTest {
  @SuppressWarnings("unchecked")
  private static PutObjectRequest sent(String key) {
    var client = mock(S3Client.class);
    new S3ImageStore(client, "bucket", "https://img.test/").put(key, new byte[] {1}, "image/jpeg");
    ArgumentCaptor<Consumer<PutObjectRequest.Builder>> request = ArgumentCaptor.forClass(Consumer.class);
    verify(client).putObject(request.capture(), any(RequestBody.class));
    var builder = PutObjectRequest.builder();
    request.getValue().accept(builder);
    return builder.build();
  }

  @Test
  void memberPicturesAreCachedForADayAndProductImagesForAYear() {
    var avatar = sent("avatars/a/b.jpg");
    assertEquals("public, max-age=86400", avatar.cacheControl());
    assertEquals("bucket", avatar.bucket());
    assertEquals("avatars/a/b.jpg", avatar.key());
    assertEquals("image/jpeg", avatar.contentType());
    assertEquals("public, max-age=31536000, immutable", sent("products/a/b.jpg").cacheControl());
  }
}
