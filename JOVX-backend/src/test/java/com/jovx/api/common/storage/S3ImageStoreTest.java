package com.jovx.api.common.storage;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Consumer;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.http.ExecutableHttpRequest;
import software.amazon.awssdk.http.HttpExecuteRequest;
import software.amazon.awssdk.http.HttpExecuteResponse;
import software.amazon.awssdk.http.SdkHttpClient;
import software.amazon.awssdk.http.SdkHttpRequest;
import software.amazon.awssdk.http.SdkHttpResponse;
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

  @Test
  void uploadsKeepTheEndpointPathAndAreSignedForTheConfiguredRegion() {
    var http = new RecordingHttp();
    try (var store = store("eu-central-1", http)) {
      store.put("avatars/a/b.jpg", new byte[] {1, 2, 3}, "image/jpeg");
    }
    var request = http.requests.getFirst();
    assertEquals("project.storage.test", request.host());
    assertEquals("/storage/v1/s3/bucket/avatars/a/b.jpg", request.encodedPath());
    assertTrue(request.firstMatchingHeader("Authorization").orElseThrow().contains("/eu-central-1/s3/aws4_request"));
  }

  @Test
  void aBlankRegionMeansAuto() {
    var http = new RecordingHttp();
    try (var store = store(" ", http)) {
      store.delete("avatars/a/b.jpg");
    }
    var authorization = http.requests.getFirst().firstMatchingHeader("Authorization").orElseThrow();
    assertTrue(authorization.contains("/auto/s3/aws4_request"));
  }

  @Test
  void uploadsSendThePictureBytesWithoutAddedChecksums() {
    var http = new RecordingHttp();
    try (var store = store("eu-central-1", http)) {
      store.put("products/a/b.jpg", new byte[] {1, 2, 3}, "image/jpeg");
    }
    var request = http.requests.getFirst();
    assertArrayEquals(new byte[] {1, 2, 3}, http.bodies.getFirst());
    assertTrue(request.headers().keySet().stream()
        .map(String::toLowerCase)
        .noneMatch(name -> name.startsWith("x-amz-checksum") || name.equals("x-amz-trailer")
            || name.equals("x-amz-sdk-checksum-algorithm")));
  }

  private static S3ImageStore store(String region, SdkHttpClient http) {
    return new S3ImageStore("https://project.storage.test/storage/v1/s3", region, "bucket", "test-key", "test-secret",
        "https://img.test/", http);
  }

  /** Records what would go over the network and answers 200. */
  private static final class RecordingHttp implements SdkHttpClient {
    final List<SdkHttpRequest> requests = new ArrayList<>();
    final List<byte[]> bodies = new ArrayList<>();

    @Override public ExecutableHttpRequest prepareRequest(HttpExecuteRequest request) {
      requests.add(request.httpRequest());
      request.contentStreamProvider().ifPresent(content -> {
        try (var stream = content.newStream()) {
          bodies.add(stream.readAllBytes());
        } catch (IOException e) {
          throw new UncheckedIOException(e);
        }
      });
      return new ExecutableHttpRequest() {
        @Override public HttpExecuteResponse call() {
          return HttpExecuteResponse.builder().response(SdkHttpResponse.builder().statusCode(200).build()).build();
        }

        @Override public void abort() { }
      };
    }

    @Override public void close() { }
  }
}
