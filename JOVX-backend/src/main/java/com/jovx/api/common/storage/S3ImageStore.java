package com.jovx.api.common.storage;

import java.net.URI;
import software.amazon.awssdk.auth.credentials.AwsBasicCredentials;
import software.amazon.awssdk.auth.credentials.StaticCredentialsProvider;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.http.urlconnection.UrlConnectionHttpClient;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.S3Configuration;

/** S3-compatible object storage (Cloudflare R2: region "auto", path-style addressing). */
public final class S3ImageStore implements ImageStore, AutoCloseable {
  private final S3Client client;
  private final String bucket;
  private final String publicBase;

  public S3ImageStore(String endpoint, String bucket, String accessKeyId, String secretAccessKey, String publicBase) {
    if (!endpoint.startsWith("https://") || !publicBase.startsWith("https://"))
      throw new IllegalArgumentException("Image storage URLs must use https");
    this.bucket = bucket;
    this.publicBase = publicBase.endsWith("/") ? publicBase : publicBase + "/";
    this.client = S3Client.builder()
        .endpointOverride(URI.create(endpoint))
        .region(Region.of("auto"))
        .credentialsProvider(StaticCredentialsProvider.create(AwsBasicCredentials.create(accessKeyId, secretAccessKey)))
        .serviceConfiguration(S3Configuration.builder().pathStyleAccessEnabled(true).build())
        .httpClient(UrlConnectionHttpClient.create())
        .build();
  }

  S3ImageStore(S3Client client, String bucket, String publicBase) {
    this.client = client;
    this.bucket = bucket;
    this.publicBase = publicBase;
  }

  public boolean configured() { return true; }

  public void put(String key, byte[] bytes, String contentType) {
    client.putObject(b -> b.bucket(bucket).key(key).contentType(contentType).cacheControl(cacheControl(key)),
        RequestBody.fromBytes(bytes));
  }

  /** Personal pictures are cached for a day so a removed one soon disappears; every other key never changes. */
  private static String cacheControl(String key) {
    return key.startsWith("avatars/") ? "public, max-age=86400" : "public, max-age=31536000, immutable";
  }

  public void delete(String key) {
    client.deleteObject(b -> b.bucket(bucket).key(key));
  }

  public String publicUrl(String key) {
    return publicBase + key;
  }

  @Override public void close() {
    client.close();
  }
}
