package com.jovx.api.keepalive.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sun.net.httpserver.HttpServer;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.ServerSocket;
import java.net.URI;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;

class KeepAlivePingerTest {
  private final List<String> requests = new CopyOnWriteArrayList<>();
  private volatile int status = 200;
  private volatile CountDownLatch arrived;
  private volatile CountDownLatch release;
  private HttpServer server;
  private String base;

  @BeforeEach
  void startServer() throws Exception {
    server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
    server.createContext("/", exchange -> {
      requests.add(exchange.getRequestMethod() + " " + exchange.getRequestURI());
      var gate = release;
      if (gate != null) {
        arrived.countDown();
        try {
          gate.await(20, TimeUnit.SECONDS);
        } catch (InterruptedException ex) {
          Thread.currentThread().interrupt();
        }
      }
      exchange.sendResponseHeaders(status, -1);
      exchange.close();
    });
    server.start();
    base = "http://127.0.0.1:" + server.getAddress().getPort();
  }

  @AfterEach
  void stopServer() {
    server.stop(0);
  }

  @ParameterizedTest
  @NullSource
  @ValueSource(strings = {"", "   "})
  void blankUrlMeansDisabled(String configured) {
    assertTrue(KeepAlivePinger.forBaseUrl(configured).isEmpty());
  }

  @ParameterizedTest
  @ValueSource(strings = {
      "jovx-backend-sy.onrender.com", "/relative/path", "ftp://example.com", "file:///etc/passwd",
      "https://", "https:///actuator", "http://exa mple.com", "https://user:secret@example.com",
      "https://example.com?next=1", "https://example.com#frag", "mailto:ops@example.com"})
  void anythingButAnAbsoluteHttpUrlMeansDisabled(String configured) {
    assertTrue(KeepAlivePinger.forBaseUrl(configured).isEmpty(), configured);
  }

  @Test
  void healthUriToleratesTrailingSlashesAndKeepsAConfiguredPath() {
    var expected = Optional.of(URI.create("https://jovx.example.com/actuator/health"));
    assertEquals(expected, KeepAlivePinger.healthUri("https://jovx.example.com"));
    assertEquals(expected, KeepAlivePinger.healthUri("https://jovx.example.com/"));
    assertEquals(expected, KeepAlivePinger.healthUri("  https://jovx.example.com//  "));
    assertEquals(Optional.of(URI.create("HTTP://jovx.example.com:8080/api/actuator/health")),
        KeepAlivePinger.healthUri("HTTP://jovx.example.com:8080/api/"));
  }

  @Test
  void pingsExactlyTheHealthEndpoint() throws Exception {
    assertTrue(ping(base));
    assertEquals(List.of("GET /actuator/health"), requests);
  }

  @Test
  void pingsTheSameEndpointWhenTheConfiguredUrlEndsWithASlash() throws Exception {
    assertTrue(ping(base + "/"));
    assertEquals(List.of("GET /actuator/health"), requests);
  }

  @Test
  void serverErrorIsSwallowed() throws Exception {
    status = 500;
    assertFalse(ping(base));
    assertEquals(List.of("GET /actuator/health"), requests);
  }

  @Test
  void redirectIsNotFollowed() throws Exception {
    status = 302;
    assertFalse(ping(base));
    assertEquals(1, requests.size());
  }

  @Test
  void connectionFailureIsSwallowed() throws Exception {
    final int closedPort;
    try (var socket = new ServerSocket(0, 1, InetAddress.getLoopbackAddress())) {
      closedPort = socket.getLocalPort();
    }
    assertFalse(ping("http://127.0.0.1:" + closedPort));
    assertTrue(requests.isEmpty());
  }

  @Test
  void aPingIsSkippedWhileThePreviousOneIsStillInFlight() throws Exception {
    arrived = new CountDownLatch(1);
    var gate = new CountDownLatch(1);
    release = gate;
    var pinger = KeepAlivePinger.forBaseUrl(base).orElseThrow();
    var first = pinger.ping();
    assertTrue(arrived.await(20, TimeUnit.SECONDS));
    assertFalse(pinger.ping().get(1, TimeUnit.SECONDS));
    assertEquals(1, requests.size());
    release = null;
    gate.countDown();
    assertTrue(first.get(30, TimeUnit.SECONDS));
    assertTrue(pinger.ping().get(30, TimeUnit.SECONDS));
    assertEquals(2, requests.size());
  }

  /** get() would rethrow anything the pinger let escape, so a plain false proves it was swallowed. */
  private static boolean ping(String configured) throws Exception {
    return KeepAlivePinger.forBaseUrl(configured).orElseThrow().ping().get(30, TimeUnit.SECONDS);
  }
}
