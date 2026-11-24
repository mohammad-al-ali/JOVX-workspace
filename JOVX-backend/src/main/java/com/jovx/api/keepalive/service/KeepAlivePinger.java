package com.jovx.api.keepalive.service;

import java.net.URI;
import java.net.URISyntaxException;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Optional;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CompletionException;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Sends {@code GET {base}/actuator/health} to the server's own public URL.
 *
 * <p>The target comes only from configuration, never from a request (no SSRF), and redirects are
 * not followed. The call is asynchronous: {@link #ping()} returns at once and the exchange runs on
 * the JDK HttpClient's own worker threads, so the shared scheduler thread is never blocked. Every
 * failure is logged and swallowed; there are no retries.
 */
public final class KeepAlivePinger {
  private static final Logger log = LoggerFactory.getLogger(KeepAlivePinger.class);
  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(20);
  /** Hard cap on the whole exchange: the request timeout alone stops at the response headers. */
  private static final Duration TOTAL_TIMEOUT = Duration.ofSeconds(30);
  private final AtomicBoolean inFlight = new AtomicBoolean();
  private final URI target;
  private final HttpClient http =
      HttpClient.newBuilder()
          .connectTimeout(CONNECT_TIMEOUT)
          .followRedirects(HttpClient.Redirect.NEVER)
          .build();

  private KeepAlivePinger(URI target) {
    this.target = target;
  }

  /** Empty when the configured value is blank or not an absolute http/https URL. */
  public static Optional<KeepAlivePinger> forBaseUrl(String configured) {
    return healthUri(configured).map(KeepAlivePinger::new);
  }

  /** {@code {base}/actuator/health}; trailing slashes of the base are ignored. */
  static Optional<URI> healthUri(String configured) {
    if (configured == null || configured.isBlank()) return Optional.empty();
    final URI base;
    try {
      base = new URI(configured.strip().replaceAll("/+$", ""));
    } catch (URISyntaxException ex) {
      return Optional.empty();
    }
    String scheme = base.getScheme();
    if (!("http".equalsIgnoreCase(scheme) || "https".equalsIgnoreCase(scheme))
        || base.getHost() == null
        || base.getUserInfo() != null
        || base.getQuery() != null
        || base.getFragment() != null) return Optional.empty();
    return Optional.of(URI.create(base + "/actuator/health"));
  }

  public URI target() {
    return target;
  }

  /**
   * Never throws and never completes exceptionally; the result is true only for a 2xx answer. At
   * most one ping is in flight: a call made while the previous one is still pending is skipped, so
   * pings can never pile up whatever the interval.
   */
  public CompletableFuture<Boolean> ping() {
    if (!inFlight.compareAndSet(false, true)) {
      log.debug("Keep-alive ping skipped: the previous one is still in flight");
      return CompletableFuture.completedFuture(false);
    }
    try {
      var request = HttpRequest.newBuilder(target).timeout(READ_TIMEOUT).GET().build();
      return http.sendAsync(request, HttpResponse.BodyHandlers.discarding())
          .orTimeout(TOTAL_TIMEOUT.toSeconds(), TimeUnit.SECONDS)
          .handle((response, failure) -> {
            inFlight.set(false);
            return failure == null ? answered(response.statusCode()) : failed(failure);
          });
    } catch (RuntimeException ex) {
      inFlight.set(false);
      return CompletableFuture.completedFuture(failed(ex));
    }
  }

  private static boolean answered(int status) {
    if (status / 100 == 2) {
      log.debug("Keep-alive ping answered {}", status);
      return true;
    }
    log.warn("Keep-alive ping answered HTTP {}", status);
    return false;
  }

  private static boolean failed(Throwable failure) {
    Throwable cause = failure instanceof CompletionException && failure.getCause() != null ? failure.getCause() : failure;
    log.warn("Keep-alive ping failed: {}", cause.getClass().getSimpleName());
    return false;
  }
}
