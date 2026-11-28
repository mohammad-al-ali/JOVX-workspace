package com.jovx.api.common.storage;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

class ImageStorageConfigurationTest {
  private static ImageStore s3(String region) {
    return new ImageStorageConfiguration().imageStore("https://storage.test/s3", region, "bucket", "test-key",
        "test-secret", "https://img.test/", "");
  }

  @ParameterizedTest
  @CsvSource({"auto", "eu-central-1"})
  void usesS3WhenEveryValueIsSet(String region) throws Exception {
    var store = assertInstanceOf(S3ImageStore.class, s3(region));
    store.close();
  }

  @ParameterizedTest
  @CsvSource({"''", "' '"})
  void theRegionHasNoDefault(String region) {
    assertInstanceOf(ImageStore.NotConfigured.class, s3(region));
  }
}
