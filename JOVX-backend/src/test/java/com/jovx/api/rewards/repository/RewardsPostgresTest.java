package com.jovx.api.rewards.repository;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.rewards.model.RewardRules;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.*;
import java.util.concurrent.*;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The points store SQL (V44 and {@link RewardsRepository}) on the isolated local PostgreSQL used by PartnerJourneyTest: a
 * fresh database migrated from V1, dropped afterwards. Skipped without JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI,
 * cloud). It needs {@code V44__rewards_store.sql} (the owner renames the .pending file) to be on the classpath.
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class RewardsPostgresTest {
  static final String DATABASE = "jovx_rewards_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  static final UUID STAFF = UUID.randomUUID(), MEMBER = UUID.randomUUID(), OTHER = UUID.randomUUID(),
      CARD = UUID.randomUUID();
  RewardsRepository repository;
  JdbcTemplate jdbc;

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_rewards_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
    var db = new JdbcTemplate(source);
    for (var account : List.of(STAFF, MEMBER, OTHER))
      db.update("INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,'ACTIVE','x','$2a$10$hash',1)",
          account.toString(), "+1202555" + String.format("%04d", Math.abs(account.hashCode()) % 10_000));
    String plan = UUID.randomUUID().toString();
    db.update("INSERT INTO membership_plans(id,name_ar,price_amount,currency,duration_months,family_slots,active,created_at)"
        + " VALUES (?,?,0,'SYP',12,0,TRUE,?)", plan, "خطة", java.sql.Timestamp.from(NOW));
    db.update("INSERT INTO members(account_id,member_number,plan_id,starts_at,expires_at,sold_by,created_at)"
        + " VALUES (?,?,?,?,?,?,?)", MEMBER.toString(), "R-0001", plan, java.sql.Timestamp.from(NOW.minusSeconds(60)),
        java.sql.Timestamp.from(NOW.plus(30, ChronoUnit.DAYS)), STAFF.toString(), java.sql.Timestamp.from(NOW));
    db.update("INSERT INTO member_cards(id,code,batch_label,status,member_account_id,registered_by,registered_at,assigned_at)"
        + " VALUES (?,?,?,'ASSIGNED',?,?,?,?)", CARD.toString(), "RWD-CARD-1", "batch", MEMBER.toString(),
        STAFF.toString(), java.sql.Timestamp.from(NOW), java.sql.Timestamp.from(NOW));
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_rewards_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  @BeforeEach
  void clean() {
    jdbc = new JdbcTemplate(source);
    repository = new RewardsRepository(source);
    for (String table : List.of("reward_admin_events", "reward_reservations", "reward_pickup_scans", "reward_products"))
      jdbc.update("DELETE FROM " + table);
  }

  Product product(int stock, Visibility visibility, Instant createdAt) {
    var p = new Product(UUID.randomUUID(), UUID.randomUUID(), "سماعة", "وصف", null, 500, stock, "فرع الميدان", 3,
        visibility, STAFF, createdAt, createdAt);
    repository.insertProduct(p);
    return p;
  }

  Reservation reservation(UUID owner, Product p, Instant madeAt) {
    var last = RewardRules.lastDay(madeAt, p.pickupMonths());
    var r = new Reservation(UUID.randomUUID(), UUID.randomUUID(), owner, p.id(), p.name(), p.pointsPrice(),
        p.pickupPlace(), last, RewardRules.expiresAt(last), Status.READY, madeAt, null, null, null, null, null, null,
        null, null, null);
    repository.insertReservation(r);
    return r;
  }

  @Test
  void theMigrationSeedsThePermissionsAndTheNotificationKinds() {
    assertEquals("ADMIN", jdbc.queryForObject("SELECT level FROM permissions WHERE id=49 AND \"key\"='rewards.manage'", String.class));
    assertEquals("ADMIN", jdbc.queryForObject("SELECT level FROM permissions WHERE id=50 AND \"key\"='rewards.handover'", String.class));
    assertEquals(0, jdbc.queryForObject("SELECT count(*) FROM permissions WHERE id IN (49,50) AND delegable_to_employee", Integer.class));
    assertEquals(0, jdbc.queryForObject("SELECT count(*) FROM role_permissions rp JOIN permissions p ON p.id=rp.permission_id"
        + " WHERE p.id IN (49,50)", Integer.class), "granted to no role");
    assertEquals(5, jdbc.queryForObject("SELECT count(*) FROM notification_event_settings WHERE kind LIKE 'REWARD_%'"
        + " AND audience='MEMBER' AND enabled", Integer.class));
  }

  @Test
  void aProductRoundTripsAndTheChecksHold() {
    var p = product(5, Visibility.PUBLISHED, NOW);
    assertEquals(p, repository.product(p.id()).orElseThrow());
    assertEquals(p, repository.productByRequest(p.requestId()).orElseThrow());
    assertEquals(p, repository.lockProduct(p.id()).orElseThrow());
    assertEquals(3, jdbc.queryForObject("SELECT pickup_months FROM reward_products WHERE id=?", Integer.class, p.id().toString()));
    repository.updateProduct(p.id(), new ProductDraft("جديد", null, 900, 7, "مكان", 6), NOW.plusSeconds(1));
    var updated = repository.product(p.id()).orElseThrow();
    assertEquals(7, updated.stock());
    assertEquals(6, updated.pickupMonths());
    assertNull(updated.description());
    repository.setVisibility(p.id(), Visibility.HIDDEN, NOW);
    repository.setImage(p.id(), "rewards/a/b.jpg", NOW);
    assertEquals("rewards/a/b.jpg", repository.product(p.id()).orElseThrow().imageKey());
    for (var bad : List.of(
        new Product(UUID.randomUUID(), UUID.randomUUID(), " ", null, null, 5, 1, "p", 3, Visibility.HIDDEN, STAFF, NOW, NOW),
        new Product(UUID.randomUUID(), UUID.randomUUID(), "a", null, null, 0, 1, "p", 3, Visibility.HIDDEN, STAFF, NOW, NOW),
        new Product(UUID.randomUUID(), UUID.randomUUID(), "a", null, null, 5, -1, "p", 3, Visibility.HIDDEN, STAFF, NOW, NOW),
        new Product(UUID.randomUUID(), UUID.randomUUID(), "a", null, null, 5, 1, " ", 3, Visibility.HIDDEN, STAFF, NOW, NOW),
        new Product(UUID.randomUUID(), UUID.randomUUID(), "a", null, null, 5, 1, "p", 0, Visibility.HIDDEN, STAFF, NOW, NOW),
        new Product(UUID.randomUUID(), p.requestId(), "a", null, null, 5, 1, "p", 3, Visibility.HIDDEN, STAFF, NOW, NOW)))
      assertThrows(org.springframework.dao.DataIntegrityViolationException.class, () -> repository.insertProduct(bad));
  }

  @Test
  void stockNeverGoesBelowZeroAndPiecesComeAndGo() {
    var p = product(1, Visibility.PUBLISHED, NOW);
    repository.takePiece(p.id(), NOW);
    repository.takePiece(p.id(), NOW); // refused by the guard in the statement, no exception
    assertEquals(0, repository.product(p.id()).orElseThrow().stock());
    repository.returnPiece(p.id(), NOW);
    assertEquals(1, repository.product(p.id()).orElseThrow().stock());
  }

  @Test
  void thePublicListShowsPublishedProductsWithStockNewestFirst() {
    var old = product(2, Visibility.PUBLISHED, NOW.minusSeconds(100));
    var recent = product(1, Visibility.PUBLISHED, NOW.minusSeconds(10));
    product(0, Visibility.PUBLISHED, NOW);
    product(9, Visibility.HIDDEN, NOW);
    var page = repository.publicPage(0, 20);
    assertEquals(2, page.total());
    assertEquals(List.of(recent.id(), old.id()), page.items().stream().map(Product::id).toList());
    assertEquals(1, repository.publicPage(1, 20).items().size());
    assertEquals(4, repository.productPage(null, null, 0, 20).total());
    assertEquals(1, repository.productPage(Visibility.HIDDEN, null, 0, 20).total());
  }

  @Test
  void theProductListIsSearchedByPartOfTheName() {
    for (String name : List.of("Speaker Pro", "سماعة لاسلكية", "Cup 50% off"))
      repository.insertProduct(new Product(UUID.randomUUID(), UUID.randomUUID(), name, "وصف", null, 500, 1,
          "فرع الميدان", 3, Visibility.PUBLISHED, STAFF, NOW, NOW));

    assertEquals(1, repository.productPage(null, "speak", 0, 20).total(), "any letter case");
    assertEquals("سماعة لاسلكية", repository.productPage(null, " لاسلك ", 0, 20).items().get(0).name());
    assertEquals(1, repository.productPage(null, "50%", 0, 20).total(), "% is a letter, not a wildcard");
    assertEquals(0, repository.productPage(null, "_", 0, 20).total());
    assertEquals(3, repository.productPage(null, "  ", 0, 20).total(), "a blank search keeps all");
    assertEquals(0, repository.productPage(Visibility.HIDDEN, "speak", 0, 20).total());
  }

  @Test
  void aReservationRoundTripsAndItsStateChecksHold() {
    var p = product(3, Visibility.PUBLISHED, NOW);
    var r = reservation(MEMBER, p, NOW);
    assertEquals(r, repository.reservation(r.id()).orElseThrow());
    assertEquals(r, repository.reservationByRequest(r.requestId()).orElseThrow());
    assertEquals(r, repository.lockReservation(r.id()).orElseThrow());
    assertThrows(org.springframework.dao.DuplicateKeyException.class, () -> repository.insertReservation(
        new Reservation(UUID.randomUUID(), r.requestId(), MEMBER, p.id(), "x", 5, "p", r.lastDay(), r.expiresAt(),
            Status.READY, NOW, null, null, null, null, null, null, null, null, null)));
    // A READY row with a delivery timestamp, or a CANCELLED one without its time, breaks the state checks.
    assertThrows(org.springframework.dao.DataIntegrityViolationException.class,
        () -> jdbc.update("UPDATE reward_reservations SET delivered_at=? WHERE id=?", java.sql.Timestamp.from(NOW), r.id().toString()));
    assertThrows(org.springframework.dao.DataIntegrityViolationException.class,
        () -> jdbc.update("UPDATE reward_reservations SET status='CANCELLED' WHERE id=?", r.id().toString()));
  }

  @Test
  void aReservationClosesOnceInAnyOfTheThreeFinalStates() {
    var p = product(3, Visibility.PUBLISHED, NOW);
    var scan = new Scan(UUID.randomUUID(), MEMBER, CARD, Method.QR, STAFF, NOW, NOW.plusSeconds(300));
    repository.insertScan(scan);
    assertEquals(scan, repository.scan(scan.id()).orElseThrow());

    var delivered = reservation(MEMBER, p, NOW);
    repository.markDelivered(delivered.id(), NOW.plusSeconds(5), STAFF, Method.QR, scan.id());
    var d = repository.reservation(delivered.id()).orElseThrow();
    assertEquals(Status.DELIVERED, d.status());
    assertEquals(STAFF, d.deliveredBy());
    assertEquals(Method.QR, d.deliveryMethod());
    assertEquals(scan.id(), d.deliveryScanId());
    repository.markCancelled(delivered.id(), NOW, STAFF, "x"); // the guard on status keeps it delivered
    repository.markExpired(delivered.id(), NOW);
    assertEquals(Status.DELIVERED, repository.reservation(delivered.id()).orElseThrow().status());

    var expired = reservation(MEMBER, p, NOW);
    repository.markExpired(expired.id(), NOW.plusSeconds(5));
    assertEquals(NOW.plusSeconds(5), repository.reservation(expired.id()).orElseThrow().expiredAt());

    var cancelled = reservation(MEMBER, p, NOW);
    repository.markCancelled(cancelled.id(), NOW, STAFF, "سبب");
    var c = repository.reservation(cancelled.id()).orElseThrow();
    assertEquals(Status.CANCELLED, c.status());
    assertEquals("سبب", c.cancelReason());
    assertEquals(STAFF, c.cancelledBy());
  }

  @Test
  void listsFilterByStatusProductMemberAndLastDayAndPageNewestFirst() {
    var a = product(5, Visibility.PUBLISHED, NOW);
    var b = product(5, Visibility.PUBLISHED, NOW);
    var r1 = reservation(MEMBER, a, NOW.minusSeconds(300));
    var r2 = reservation(OTHER, b, NOW.minusSeconds(200));
    var r3 = reservation(MEMBER, b, NOW.minusSeconds(100));
    repository.markCancelled(r3.id(), NOW, STAFF, "x");

    assertEquals(List.of(r3.id(), r2.id(), r1.id()),
        repository.adminPage(new ReservationFilter(null, null, null, null, null), 0, 20).items().stream().map(Reservation::id).toList());
    assertEquals(1, repository.adminPage(new ReservationFilter(Status.CANCELLED, null, null, null, null), 0, 20).total());
    assertEquals(2, repository.adminPage(new ReservationFilter(null, b.id(), null, null, null), 0, 20).total());
    assertEquals(2, repository.adminPage(new ReservationFilter(null, null, Set.of(MEMBER), null, null), 0, 20).total());
    assertEquals(0, repository.adminPage(new ReservationFilter(null, null, Set.of(), null, null), 0, 20).total());
    assertEquals(3, repository.adminPage(new ReservationFilter(null, null, null, r1.lastDay(), r3.lastDay()), 0, 20).total());
    assertEquals(0, repository.adminPage(new ReservationFilter(null, null, null, LocalDate.of(2099, 1, 1), null), 0, 20).total());
    assertEquals(2, repository.memberPage(MEMBER, null, 0, 20).total());
    assertEquals(1, repository.memberPage(MEMBER, Status.READY, 0, 20).total());
    assertEquals(1, repository.memberPage(MEMBER, null, 1, 20).items().size());
    assertEquals(List.of(r1.id()), repository.collectable(MEMBER, NOW).stream().map(Reservation::id).toList());
    assertEquals(List.of(), repository.collectable(MEMBER, r1.expiresAt()));
  }

  @Test
  void expiryAndReminderWorkListsAndTheOnceOnlyMark() {
    var p = product(5, Visibility.PUBLISHED, NOW);
    var due = reservation(MEMBER, p, Instant.parse("2026-01-10T10:00:00Z"));
    var fresh = reservation(MEMBER, p, NOW);
    assertEquals(List.of(due.id()), ids(repository.expired(NOW, null, 10)));
    assertEquals(List.of(), ids(repository.expired(due.expiresAt().minusSeconds(1), null, 10)));
    assertEquals(List.of(due.id()), ids(repository.expired(due.expiresAt(), null, 10)));
    assertEquals(List.of(), ids(repository.expired(NOW, due, 10)), "nothing after the last row");

    var horizon = fresh.lastDay().minusDays(RewardRules.REMINDER_DAYS);
    assertEquals(List.of(), repository.remindable(NOW, horizon.minusDays(1), null, 10));
    assertEquals(List.of(fresh.id()), ids(repository.remindable(NOW, horizon.plusDays(3), null, 10)));
    assertEquals(List.of(), ids(repository.remindable(NOW, horizon.plusDays(3), fresh, 10)));
    assertEquals(List.of(fresh.id()), ids(repository.remindable(NOW, fresh.lastDay(), null, 10)), "the last day itself is in");
    assertEquals(List.of(), repository.remindable(NOW, fresh.lastDay().minusDays(1), null, 10), "the day before it is out");
    assertTrue(repository.markReminded(fresh.id(), NOW));
    assertFalse(repository.markReminded(fresh.id(), NOW));
    assertEquals(List.of(), repository.remindable(NOW, horizon.plusDays(3), null, 10));
  }

  @Test
  void aProductRowLockMakesReservationsWaitAndSeeTheStockLeft() throws Exception {
    var p = product(1, Visibility.PUBLISHED, NOW);
    var tx = new TransactionTemplate(new JdbcTransactionManager(source));
    var locked = new CountDownLatch(1);
    var pool = Executors.newFixedThreadPool(2);
    try {
      Future<Integer> first = pool.submit(() -> tx.execute(s -> {
        var seen = repository.lockProduct(p.id()).orElseThrow();
        locked.countDown();
        sleep(400);
        if (seen.stock() > 0) repository.takePiece(p.id(), NOW);
        return seen.stock();
      }));
      assertTrue(locked.await(5, TimeUnit.SECONDS));
      Future<Integer> second = pool.submit(() -> tx.execute(s -> {
        var seen = repository.lockProduct(p.id()).orElseThrow(); // waits for the first commit
        if (seen.stock() > 0) repository.takePiece(p.id(), NOW);
        return seen.stock();
      }));
      assertEquals(1, first.get(10, TimeUnit.SECONDS));
      assertEquals(0, second.get(10, TimeUnit.SECONDS), "the second sees the piece already gone");
    } finally {
      pool.shutdownNow();
    }
    assertEquals(0, repository.product(p.id()).orElseThrow().stock());
  }

  static List<UUID> ids(List<Reservation> found) {
    return found.stream().map(Reservation::id).toList();
  }

  static void sleep(long millis) {
    try {
      Thread.sleep(millis);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
    }
  }

  @Test
  void accountDeletionHelpersLockCloseAndClean() {
    var p = product(5, Visibility.PUBLISHED, NOW);
    var open = reservation(MEMBER, p, NOW);
    var theirs = reservation(OTHER, p, NOW);
    var used = new Scan(UUID.randomUUID(), MEMBER, CARD, Method.CARD, STAFF, NOW, NOW.plusSeconds(300));
    var unused = new Scan(UUID.randomUUID(), MEMBER, CARD, Method.QR, STAFF, NOW, NOW.plusSeconds(300));
    repository.insertScan(used);
    repository.insertScan(unused);
    var delivered = reservation(MEMBER, p, NOW.minusSeconds(5));
    repository.markDelivered(delivered.id(), NOW, STAFF, Method.CARD, used.id());
    var cancelled = reservation(MEMBER, p, NOW.minusSeconds(10));
    repository.markCancelled(cancelled.id(), NOW, STAFF, "اسم العضو");

    assertEquals(List.of(open.id()), repository.lockReady(MEMBER).stream().map(Reservation::id).toList());
    repository.markCancelled(open.id(), NOW, null, null);
    var system = repository.reservation(open.id()).orElseThrow();
    assertEquals(Status.CANCELLED, system.status());
    assertNull(system.cancelledBy());
    repository.clearCancelReasons(MEMBER);
    assertNull(repository.reservation(cancelled.id()).orElseThrow().cancelReason());
    repository.deleteUnusedScans(MEMBER);
    assertTrue(repository.scan(used.id()).isPresent(), "a delivery refers to it");
    assertTrue(repository.scan(unused.id()).isEmpty());
    assertEquals(Status.READY, repository.reservation(theirs.id()).orElseThrow().status());
  }

  @Test
  void theAuditLogNeedsATarget() {
    var p = product(5, Visibility.PUBLISHED, NOW);
    var r = reservation(MEMBER, p, NOW);
    repository.audit(p.id(), null, STAFF, "STOCK_CHANGED", "5>8", NOW);
    repository.audit(p.id(), r.id(), STAFF, "RESERVATION_CANCELLED", null, NOW);
    assertEquals(2, jdbc.queryForObject("SELECT count(*) FROM reward_admin_events", Integer.class));
    assertThrows(org.springframework.dao.DataIntegrityViolationException.class,
        () -> repository.audit(null, null, STAFF, "NOTHING", null, NOW));
  }

  // ---- concurrency (the repository calls of RewardReservationService.reserve, in its order) ----

  /** One transaction as the service runs it: the request, then the product, the reservation and the piece. */
  UUID reserveOnce(TransactionTemplate tx, UUID productId, UUID owner, UUID requestId) {
    return tx.execute(s -> {
      repository.lockRequest(requestId);
      var earlier = repository.reservationByRequest(requestId);
      if (earlier.isPresent()) return earlier.get().id();
      var p = repository.lockProduct(productId).orElseThrow();
      if (p.stock() < 1) return null;
      var last = RewardRules.lastDay(NOW, p.pickupMonths());
      var r = new Reservation(UUID.randomUUID(), requestId, owner, productId, p.name(), p.pointsPrice(),
          p.pickupPlace(), last, RewardRules.expiresAt(last), Status.READY, NOW, null, null, null, null, null, null,
          null, null, null);
      repository.insertReservation(r);
      repository.takePiece(productId, NOW);
      return r.id();
    });
  }

  /** Runs both calls at the same moment on their own connections and returns their answers. */
  static List<UUID> inParallel(java.util.concurrent.Callable<UUID> one, java.util.concurrent.Callable<UUID> two)
      throws Exception {
    var pool = Executors.newFixedThreadPool(2);
    var start = new CyclicBarrier(2);
    try {
      var results = new ArrayList<Future<UUID>>();
      for (var call : List.of(one, two))
        results.add(pool.submit(() -> {
          start.await(5, TimeUnit.SECONDS);
          return call.call();
        }));
      var answers = new ArrayList<UUID>();
      for (var f : results) answers.add(f.get(20, TimeUnit.SECONDS));
      return answers;
    } finally {
      pool.shutdownNow();
    }
  }

  @Test
  void twoParallelReservationsForTheLastPieceGiveItToExactlyOne() throws Exception {
    var p = product(1, Visibility.PUBLISHED, NOW);
    var tx = new TransactionTemplate(new JdbcTransactionManager(source));

    var answers = inParallel(() -> reserveOnce(tx, p.id(), MEMBER, UUID.randomUUID()),
        () -> reserveOnce(tx, p.id(), OTHER, UUID.randomUUID()));

    assertEquals(1, answers.stream().filter(Objects::nonNull).count(), "one got the piece, the other found none");
    assertEquals(0, repository.product(p.id()).orElseThrow().stock());
    assertEquals(1, jdbc.queryForObject("SELECT count(*) FROM reward_reservations WHERE product_id=?", Integer.class,
        p.id().toString()));
  }

  @Test
  void twoParallelReservationsWithOneRequestIdMakeOneReservationAndTakeOnePiece() throws Exception {
    var p = product(5, Visibility.PUBLISHED, NOW);
    var tx = new TransactionTemplate(new JdbcTransactionManager(source));
    var request = UUID.randomUUID();

    var answers = inParallel(() -> reserveOnce(tx, p.id(), MEMBER, request), () -> reserveOnce(tx, p.id(), MEMBER, request));

    assertNotNull(answers.get(0));
    assertEquals(answers.get(0), answers.get(1), "the retry is answered with the first reservation");
    assertEquals(4, repository.product(p.id()).orElseThrow().stock());
    assertEquals(1, jdbc.queryForObject("SELECT count(*) FROM reward_reservations WHERE request_id=?", Integer.class,
        request.toString()));
  }
}
