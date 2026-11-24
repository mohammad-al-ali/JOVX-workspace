package com.jovx.api.keepalive.config;

import static org.assertj.core.api.Assertions.assertThat;

import com.sun.net.httpserver.HttpServer;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.scheduling.config.ScheduledTaskHolder;

/** No database and no web server: only the keep-alive configuration plus plain scheduling. */
@ExtendWith(OutputCaptureExtension.class)
class KeepAliveConfigurationTest {
  private final ApplicationContextRunner runner =
      new ApplicationContextRunner().withUserConfiguration(KeepAliveConfiguration.class);

  @Test
  void blankUrlCreatesNoBeanAndNoLogNoise(CapturedOutput output) {
    runner.withPropertyValues("jovx.keep-alive.url=  ")
        .run(context -> assertThat(context).hasNotFailed().doesNotHaveBean(KeepAliveConfiguration.class));
    runner.withPropertyValues("jovx.keep-alive.url=https://jovx.example.com", "jovx.keep-alive.enabled=false")
        .run(context -> assertThat(context).hasNotFailed().doesNotHaveBean(KeepAliveConfiguration.class));
    runner.run(context -> assertThat(context).hasNotFailed().doesNotHaveBean(KeepAliveConfiguration.class));
    // Only this configuration's own logger: a ping still in flight from another test may log on a pool thread.
    assertThat(output.getAll()).doesNotContain("KeepAliveConfiguration").doesNotContain("Keep-alive is disabled");
  }

  @Test
  void invalidUrlWarnsOnceAndSchedulesNothing(CapturedOutput output) {
    runner.withPropertyValues("jovx.keep-alive.url=jovx-backend-sy.onrender.com").run(context -> {
      assertThat(context).hasNotFailed();
      assertThat(scheduled(context)).isZero();
    });
    assertThat(output.getAll().split("Keep-alive is disabled", -1)).hasSize(2);
    assertThat(output.getAll()).contains("WARN");
  }

  @Test
  void unusableIntervalWarnsAndSchedulesNothing(CapturedOutput output) {
    for (String interval : List.of("0s", "-5m", "soon", "13"))
      runner.withPropertyValues("jovx.keep-alive.url=https://jovx.example.com", "jovx.keep-alive.interval=" + interval)
          .run(context -> {
            assertThat(context).hasNotFailed();
            assertThat(scheduled(context)).isZero();
          });
    assertThat(output.getAll().split("jovx.keep-alive.interval must be a positive duration", -1)).hasSize(5);
  }

  @Test
  void intervalAtOrAboveTheIdleLimitStillRunsButWarns(CapturedOutput output) {
    runner.withPropertyValues("jovx.keep-alive.url=https://jovx.example.com", "jovx.keep-alive.interval=15m")
        .run(context -> assertThat(scheduled(context)).isOne());
    assertThat(output.getAll()).contains("is not shorter than");
  }

  @Test
  void validUrlIsScheduledOnceWithTheDefaultInterval() {
    runner.withPropertyValues("jovx.keep-alive.url=https://jovx.example.com/").run(context -> {
      assertThat(context).hasNotFailed();
      var tasks = context.getBean(ScheduledTaskHolder.class).getScheduledTasks();
      assertThat(tasks).hasSize(1);
      var task = (org.springframework.scheduling.config.FixedRateTask) tasks.iterator().next().getTask();
      assertThat(task.getIntervalDuration()).hasMinutes(13);
      assertThat(task.getInitialDelayDuration()).hasMinutes(13);
    });
  }

  @Test
  void theSchedulerActuallyPingsTheConfiguredHealthEndpoint() throws Exception {
    List<String> requests = new CopyOnWriteArrayList<>();
    var twice = new CountDownLatch(2);
    var server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
    server.createContext("/", exchange -> {
      requests.add(exchange.getRequestMethod() + " " + exchange.getRequestURI());
      exchange.sendResponseHeaders(200, -1);
      exchange.close();
      twice.countDown();
    });
    server.start();
    try {
      runner.withPropertyValues(
              "jovx.keep-alive.url=http://127.0.0.1:" + server.getAddress().getPort() + "/",
              "jovx.keep-alive.interval=150ms",
              "jovx.keep-alive.from=00:00",
              "jovx.keep-alive.until=00:00")
          .run(context -> assertThat(twice.await(20, TimeUnit.SECONDS)).isTrue());
    } finally {
      server.stop(0);
    }
    assertThat(requests).isNotEmpty().containsOnly("GET /actuator/health");
  }

  @Test
  void invalidWindowWarnsAndSchedulesNothing(CapturedOutput output) {
    for (String[] bad : new String[][] {{"Nowhere/City", "07:00", "01:00"}, {"Asia/Damascus", "7", "01:00"}, {"Asia/Damascus", "07:00", "late"}})
      runner.withPropertyValues(
              "jovx.keep-alive.url=https://jovx.example.com",
              "jovx.keep-alive.zone=" + bad[0],
              "jovx.keep-alive.from=" + bad[1],
              "jovx.keep-alive.until=" + bad[2])
          .run(context -> {
            assertThat(context).hasNotFailed();
            assertThat(scheduled(context)).isZero();
          });
    assertThat(output.getAll().split("jovx.keep-alive.zone/from/until must look like", -1)).hasSize(4);
  }

  @Test
  void aTickPingsOnlyInsideTheDamascusWindow() throws Exception {
    List<String> requests = new CopyOnWriteArrayList<>();
    var server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
    server.createContext("/", exchange -> {
      requests.add(exchange.getRequestMethod() + " " + exchange.getRequestURI());
      exchange.sendResponseHeaders(200, -1);
      exchange.close();
    });
    server.start();
    try {
      runner.withPropertyValues("jovx.keep-alive.url=http://127.0.0.1:" + server.getAddress().getPort())
          .run(context -> {
            var config = context.getBean(KeepAliveConfiguration.class);
            config.tick(java.time.Instant.parse("2026-11-24T22:00:00Z")); // 01:00 Damascus: closed
            config.tick(java.time.Instant.parse("2026-11-25T00:30:00Z")); // 03:30 Damascus: closed
            config.tick(java.time.Instant.parse("2026-11-25T03:59:59Z")); // 06:59:59 Damascus: closed
            Thread.sleep(500);
            assertThat(requests).isEmpty();
            config.tick(java.time.Instant.parse("2026-11-25T04:00:00Z")); // 07:00 Damascus: open
            long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(20);
            while (requests.isEmpty() && System.nanoTime() < deadline) Thread.sleep(25);
          });
    } finally {
      server.stop(0);
    }
    assertThat(requests).containsExactly("GET /actuator/health");
  }

  private static int scheduled(org.springframework.context.ApplicationContext context) {
    return context.getBean(ScheduledTaskHolder.class).getScheduledTasks().size();
  }
}
