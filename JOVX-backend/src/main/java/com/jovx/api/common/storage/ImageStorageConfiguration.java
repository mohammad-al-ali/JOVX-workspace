package com.jovx.api.common.storage;

import java.nio.file.Path;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnMissingBean;
import org.springframework.context.annotation.*;

/** The one image processor and image store shared by every module that accepts uploads. */
@Configuration(proxyBeanMethods = false)
@Profile("local-postgres")
public class ImageStorageConfiguration {
  @Bean
  ImageProcessor imageProcessor() {
    return new ImageProcessor();
  }

  /**
   * S3 (Cloudflare R2 or Supabase Storage) when all STORAGE_S3_* values and STORAGE_PUBLIC_BASE_URL are
   * present; otherwise a local directory when STORAGE_LOCAL_DIR is set (development only); otherwise
   * uploads are refused with IMAGE_STORAGE_NOT_CONFIGURED and everything else keeps working.
   */
  @Bean
  @ConditionalOnMissingBean(ImageStore.class)
  ImageStore imageStore(
      @Value("${jovx.storage.s3.endpoint:}") String endpoint,
      @Value("${jovx.storage.s3.region:}") String region,
      @Value("${jovx.storage.s3.bucket:}") String bucket,
      @Value("${jovx.storage.s3.access-key-id:}") String accessKey,
      @Value("${jovx.storage.s3.secret-access-key:}") String secret,
      @Value("${jovx.storage.public-base-url:}") String publicBase,
      @Value("${jovx.storage.local-dir:}") String localDir) {
    if (!endpoint.isBlank() && !region.isBlank() && !bucket.isBlank() && !accessKey.isBlank() && !secret.isBlank()
        && !publicBase.isBlank())
      return new S3ImageStore(endpoint.strip(), region.strip(), bucket.strip(), accessKey.strip(), secret.strip(),
          publicBase.strip());
    if (!localDir.isBlank()) return new LocalImageStore(Path.of(localDir.strip()));
    return new ImageStore.NotConfigured();
  }
}
