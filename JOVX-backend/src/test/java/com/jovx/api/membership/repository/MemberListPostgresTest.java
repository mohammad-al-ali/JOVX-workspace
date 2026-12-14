package com.jovx.api.membership.repository;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.membership.model.MembershipModels.*;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Timestamp;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;
import java.util.stream.Collectors;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * The staff member list SQL ({@link MembershipRepository#memberPage}) on the isolated local PostgreSQL used by
 * PartnerJourneyTest: a fresh database migrated from V1, dropped afterwards. Skipped without
 * JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI, cloud).
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class MemberListPostgresTest {
  static final String DATABASE = "jovx_member_list_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  static final UUID STAFF = UUID.randomUUID();
  MembershipRepository repository;
  JdbcTemplate jdbc;
  UUID gold, silver;
  int sequence;

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_member_list_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
    new JdbcTemplate(source).update(
        "INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,'ACTIVE','Admin','$2a$10$hash',1)",
        STAFF.toString(), "+12025550999");
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_member_list_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  @BeforeEach
  void clean() {
    jdbc = new JdbcTemplate(source);
    repository = new MembershipRepository(source);
    for (String table : List.of("member_cards", "members", "membership_plans")) jdbc.update("DELETE FROM " + table);
    jdbc.update("DELETE FROM users WHERE id<>?", STAFF.toString());
    gold = plan("Gold");
    silver = plan("Silver");
    sequence = 0;
  }

  UUID plan(String name) {
    UUID id = UUID.randomUUID();
    jdbc.update("INSERT INTO membership_plans(id,name_ar,price_amount,currency,duration_months,family_slots,active,created_at)"
        + " VALUES (?,?,1000,'SYP',6,0,TRUE,?)", id.toString(), name, Timestamp.from(NOW));
    return id;
  }

  /** A member created {@code ageSeconds} ago; the account is PENDING unless activated. */
  UUID member(long ageSeconds, UUID plan, Instant expires, boolean activated, CardStatus card, boolean deleted) {
    UUID id = UUID.randomUUID();
    int n = ++sequence;
    jdbc.update("INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,?,?,'$2a$10$hash',4)",
        id.toString(), "+1202555" + String.format("%04d", n), activated ? "ACTIVE" : "PENDING", "Member " + n);
    Instant created = NOW.minusSeconds(ageSeconds);
    jdbc.update("INSERT INTO members(account_id,member_number,plan_id,starts_at,expires_at,sold_by,created_at,deleted_at)"
            + " VALUES (?,?,?,?,?,?,?,?)",
        id.toString(), String.format("JVX-%06d", n), plan.toString(), Timestamp.from(expires.minus(Duration.ofDays(180))),
        Timestamp.from(expires), STAFF.toString(), Timestamp.from(created), deleted ? Timestamp.from(NOW) : null);
    if (card != null)
      jdbc.update("INSERT INTO member_cards(id,code,batch_label,status,member_account_id,registered_by,registered_at,"
              + "assigned_at,suspended_at) VALUES (?,?,'b',?,?,?,?,?,?)",
          UUID.randomUUID().toString(), "CARD-" + String.format("%06d", n), card.name(), id.toString(),
          STAFF.toString(), Timestamp.from(created), Timestamp.from(created),
          card == CardStatus.SUSPENDED ? Timestamp.from(NOW) : null);
    return id;
  }

  static MemberFilter all() {
    return new MemberFilter(null, null, null, NOW, null, null, null, null);
  }

  List<UUID> page(MemberFilter filter, int offset, int limit) {
    return repository.memberPage(filter, offset, limit).stream().map(Member::accountId).toList();
  }

  static MemberFilter with(MemberFilter f, String number, Set<UUID> identity, MembershipState state, UUID plan,
      CardStatus card, Boolean activated, Set<UUID> pending) {
    return new MemberFilter(number, identity, state, f.now(), plan, card, activated, pending);
  }

  @Test
  void newestFirstThenByIdSoPagesNeverRepeatOrSkipEvenForTheSameInstant() {
    var ids = new ArrayList<UUID>();
    // Five members created in the same microsecond: only the account id can order them.
    for (int i = 0; i < 5; i++) ids.add(member(100, gold, NOW.plus(Duration.ofDays(30)), true, CardStatus.ASSIGNED, false));
    UUID newest = member(1, gold, NOW.plus(Duration.ofDays(30)), true, CardStatus.ASSIGNED, false);
    UUID oldest = member(1000, gold, NOW.plus(Duration.ofDays(30)), true, CardStatus.ASSIGNED, false);
    var whole = page(all(), 0, 100);
    assertEquals(7, whole.size());
    assertEquals(newest, whole.getFirst());
    assertEquals(oldest, whole.getLast());
    var tied = new ArrayList<>(ids);
    tied.sort(Comparator.comparing(UUID::toString).reversed());
    assertEquals(tied, whole.subList(1, 6), "ties end in the account id, descending");
    var paged = new ArrayList<UUID>();
    for (int offset = 0; offset < 7; offset += 2) paged.addAll(page(all(), offset, 2));
    assertEquals(whole, paged);
    assertEquals(List.of(), page(all(), 7, 2), "an offset past the end is an empty page");
    assertEquals(List.of(), page(all(), 1000, 100));
  }

  @Test
  void aDeletedMembershipIsNeverListed() {
    member(10, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, true);
    UUID kept = member(20, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, false);
    assertEquals(List.of(kept), page(all(), 0, 50));
  }

  @Test
  void stateComparesTheExpiryWithNowAndTheExpiryInstantItselfIsExpired() {
    UUID active = member(10, gold, NOW.plusSeconds(1), true, CardStatus.ASSIGNED, false);
    UUID atTheInstant = member(20, gold, NOW, true, CardStatus.ASSIGNED, false);
    UUID expired = member(30, gold, NOW.minusSeconds(1), true, CardStatus.ASSIGNED, false);
    assertEquals(List.of(active), page(with(all(), null, null, MembershipState.ACTIVE, null, null, null, null), 0, 50));
    assertEquals(List.of(atTheInstant, expired),
        page(with(all(), null, null, MembershipState.EXPIRED, null, null, null, null), 0, 50));
  }

  @Test
  void activationUsesTheSetOfPendingAccounts() {
    UUID pending = member(10, gold, NOW.plus(Duration.ofDays(1)), false, CardStatus.ASSIGNED, false);
    UUID active = member(20, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, false);
    var pendingSet = Set.of(pending);
    assertEquals(List.of(active), page(with(all(), null, null, null, null, null, true, pendingSet), 0, 50));
    assertEquals(List.of(pending), page(with(all(), null, null, null, null, null, false, pendingSet), 0, 50));
    // Nobody pending: everyone is activated and nobody is not.
    assertEquals(List.of(pending, active), page(with(all(), null, null, null, null, null, true, Set.of()), 0, 50));
    assertEquals(List.of(), page(with(all(), null, null, null, null, null, false, Set.of()), 0, 50));
  }

  @Test
  void cardStatusAndPlanFilters() {
    UUID fine = member(10, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, false);
    UUID suspended = member(20, silver, NOW.plus(Duration.ofDays(1)), true, CardStatus.SUSPENDED, false);
    assertEquals(List.of(fine), page(with(all(), null, null, null, null, CardStatus.ASSIGNED, null, null), 0, 50));
    assertEquals(List.of(suspended), page(with(all(), null, null, null, null, CardStatus.SUSPENDED, null, null), 0, 50));
    assertEquals(List.of(suspended), page(with(all(), null, null, null, silver, null, null, null), 0, 50));
    assertEquals(List.of(), page(with(all(), null, null, null, silver, CardStatus.ASSIGNED, null, null), 0, 50));
    assertEquals(List.of(), page(with(all(), null, null, null, UUID.randomUUID(), null, null, null), 0, 50));
  }

  @Test
  void searchMatchesTheNumberOrTheIdentityMatchesAndNothingElse() {
    UUID one = member(10, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, false);
    UUID two = member(20, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, false);
    UUID three = member(30, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, false);
    assertEquals(List.of(two), page(with(all(), "jvx-000002", Set.of(), null, null, null, null, null), 0, 50),
        "the number, case-insensitively");
    assertEquals(List.of(three), page(with(all(), null, Set.of(three), null, null, null, null, null), 0, 50));
    assertEquals(List.of(one, two), page(with(all(), "000002", Set.of(one), null, null, null, null, null), 0, 50),
        "number or identity");
    assertEquals(List.of(), page(with(all(), null, Set.of(), null, null, null, null, null), 0, 50),
        "a text nothing matches lists nothing");
  }

  @Test
  void everyFilterAndTheSearchCombineWithAnd() {
    UUID target = member(10, gold, NOW.plus(Duration.ofDays(1)), false, CardStatus.ASSIGNED, false);
    member(20, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, false);   // activated
    member(30, gold, NOW.minusSeconds(5), false, CardStatus.ASSIGNED, false);           // expired
    member(40, silver, NOW.plus(Duration.ofDays(1)), false, CardStatus.ASSIGNED, false); // other plan
    member(50, gold, NOW.plus(Duration.ofDays(1)), false, CardStatus.SUSPENDED, false);  // card
    var everyone = new HashSet<UUID>(jdbc.queryForList("SELECT account_id FROM members", String.class).stream()
        .map(UUID::fromString).toList());
    var pending = everyone.stream().filter(id -> {
      String status = jdbc.queryForObject("SELECT status FROM users WHERE id=?", String.class, id.toString());
      return status.equals("PENDING");
    }).collect(Collectors.toSet());
    var filter = with(all(), null, everyone, MembershipState.ACTIVE, gold, CardStatus.ASSIGNED, false, pending);
    assertEquals(List.of(target), page(filter, 0, 50));
  }

  @Test
  void aLargeIdentitySetIsOneParameterNotOnePlaceholderPerId() {
    UUID mine = member(10, gold, NOW.plus(Duration.ofDays(1)), true, CardStatus.ASSIGNED, false);
    var many = new HashSet<UUID>();
    for (int i = 0; i < 40000; i++) many.add(UUID.randomUUID());
    many.add(mine);
    assertEquals(List.of(mine), page(with(all(), null, many, null, null, null, null, null), 0, 50));
  }
}
