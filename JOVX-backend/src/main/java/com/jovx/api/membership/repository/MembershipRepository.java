package com.jovx.api.membership.repository;

import com.jovx.api.membership.model.MembershipModels.*;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

/**
 * Membership-owned tables only. Account facts come through security::api. A deleted membership
 * ({@code deleted_at}) is invisible to every member lookup.
 */
@Repository
@Profile("local-postgres")
public final class MembershipRepository {
  private static final String PLAN_COLUMNS =
      "id,name_ar,price_amount,currency,duration_months,family_slots,active";
  private static final String MEMBER_COLUMNS =
      "account_id,member_number,plan_id,starts_at,expires_at";
  private static final String NOT_DELETED = "deleted_at IS NULL";
  private static final String CARD_COLUMNS =
      "id,code,batch_label,status,member_account_id,registered_at,assigned_at,suspended_at";
  private static final String PAYMENT_COLUMNS =
      "id,request_id,member_account_id,plan_id,kind,amount,currency,method,reference,"
          + "previous_expires_at,new_expires_at,recorded_by,created_at";
  private final JdbcTemplate jdbc;

  public MembershipRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  // ---- plans ----

  public List<Plan> plans(boolean activeOnly) {
    return jdbc.query(
        "SELECT " + PLAN_COLUMNS + " FROM membership_plans"
            + (activeOnly ? " WHERE active" : "") + " ORDER BY active DESC, price_amount, name_ar",
        PLAN);
  }

  public Optional<Plan> plan(UUID id) {
    return first(jdbc.query("SELECT " + PLAN_COLUMNS + " FROM membership_plans WHERE id=?", PLAN, id.toString()));
  }

  public void insertPlan(Plan plan, Instant now) {
    jdbc.update(
        "INSERT INTO membership_plans(id,name_ar,price_amount,currency,duration_months,family_slots,active,created_at)"
            + " VALUES (?,?,?,?,?,?,?,?)",
        plan.id().toString(), plan.name(), plan.priceAmount(), plan.currency(), plan.durationMonths(),
        plan.familySlots(), plan.active(), ts(now));
  }

  public boolean updatePlan(Plan plan) {
    return jdbc.update(
            "UPDATE membership_plans SET name_ar=?,price_amount=?,currency=?,duration_months=?,family_slots=?,active=?"
                + " WHERE id=?",
            plan.name(), plan.priceAmount(), plan.currency(), plan.durationMonths(), plan.familySlots(),
            plan.active(), plan.id().toString())
        == 1;
  }

  // ---- cards ----

  /** Inserts a printed card unless the code is already registered. */
  public boolean insertCard(String code, String batch, UUID registrar, Instant now) {
    return jdbc.update(
            "INSERT INTO member_cards(id,code,batch_label,status,registered_by,registered_at)"
                + " VALUES (?,?,?,'IN_STOCK',?,?) ON CONFLICT (code) DO NOTHING",
            UUID.randomUUID().toString(), code, batch, registrar.toString(), ts(now))
        == 1;
  }

  public List<Card> cards(CardStatus status, String codeFragment, int limit) {
    var sql = new StringBuilder("SELECT " + CARD_COLUMNS + " FROM member_cards WHERE 1=1");
    var args = new ArrayList<Object>();
    if (status != null) { sql.append(" AND status=?"); args.add(status.name()); }
    if (codeFragment != null && !codeFragment.isBlank()) {
      sql.append(" AND (code ILIKE ? ESCAPE '\\' OR batch_label ILIKE ? ESCAPE '\\')");
      String like = "%" + codeFragment.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
      args.add(like); args.add(like);
    }
    sql.append(" ORDER BY registered_at DESC, code LIMIT ?");
    args.add(Math.max(1, Math.min(limit, 200)));
    return jdbc.query(sql.toString(), CARD, args.toArray());
  }

  public Map<CardStatus, Long> cardCounts() {
    var result = new EnumMap<CardStatus, Long>(CardStatus.class);
    for (var s : CardStatus.values()) result.put(s, 0L);
    jdbc.query("SELECT status,COUNT(*) FROM member_cards GROUP BY status",
        (org.springframework.jdbc.core.RowCallbackHandler) r -> result.put(CardStatus.valueOf(r.getString(1)), r.getLong(2)));
    return result;
  }

  public Optional<Card> cardByCodeForUpdate(String code) {
    return first(jdbc.query("SELECT " + CARD_COLUMNS + " FROM member_cards WHERE code=? FOR UPDATE", CARD, code));
  }

  public Optional<Card> cardOf(UUID member) {
    return first(jdbc.query("SELECT " + CARD_COLUMNS + " FROM member_cards WHERE member_account_id=? AND replaced_at IS NULL", CARD, member.toString()));
  }

  public Map<UUID, Card> cardsOf(Collection<UUID> members) {
    var result = new HashMap<UUID, Card>();
    if (members.isEmpty()) return result;
    var keys = members.stream().map(UUID::toString).toList();
    String marks = String.join(",", Collections.nCopies(keys.size(), "?"));
    for (var c : jdbc.query("SELECT " + CARD_COLUMNS + " FROM member_cards WHERE member_account_id IN (" + marks + ") AND replaced_at IS NULL", CARD, keys.toArray()))
      result.put(c.member(), c);
    return result;
  }

  public void assignCard(UUID card, UUID member, Instant now) {
    if (jdbc.update("UPDATE member_cards SET status='ASSIGNED',member_account_id=?,assigned_at=? WHERE id=? AND status='IN_STOCK'",
            member.toString(), ts(now), card.toString()) != 1)
      throw new IllegalStateException("Card was not in stock");
  }

  public boolean suspendCard(UUID member, Instant now) {
    return jdbc.update("UPDATE member_cards SET status='SUSPENDED',suspended_at=? WHERE member_account_id=? AND status='ASSIGNED'",
            ts(now), member.toString()) == 1;
  }

  /** Back in use after a suspension; a replaced card never comes back. */
  public boolean reactivateCard(UUID member) {
    return jdbc.update("UPDATE member_cards SET status='ASSIGNED',suspended_at=NULL WHERE member_account_id=?"
            + " AND status='SUSPENDED' AND replaced_at IS NULL", member.toString()) == 1;
  }

  /** Ends the member's current card for good, so that another can be assigned. */
  public void replaceCard(UUID member, Instant now) {
    jdbc.update("UPDATE member_cards SET status='SUSPENDED',suspended_at=COALESCE(suspended_at,?),replaced_at=?"
            + " WHERE member_account_id=? AND replaced_at IS NULL", ts(now), ts(now), member.toString());
  }

  // ---- members ----

  public String nextMemberNumberValue() {
    return Long.toString(jdbc.queryForObject("SELECT nextval('member_number_seq')", Long.class));
  }

  public void insertMember(Member m, UUID seller, Instant now) {
    jdbc.update("INSERT INTO members(account_id,member_number,plan_id,starts_at,expires_at,sold_by,created_at) VALUES (?,?,?,?,?,?,?)",
        m.accountId().toString(), m.memberNumber(), m.planId().toString(), ts(m.startsAt()), ts(m.expiresAt()),
        seller.toString(), ts(now));
  }

  /** Members whose current term ends in [from, to); suspended cards still get the reminder. */
  public List<Member> membersExpiringBetween(Instant from, Instant to) {
    return jdbc.query("SELECT " + MEMBER_COLUMNS + " FROM members WHERE expires_at>=? AND expires_at<? AND " + NOT_DELETED
            + " ORDER BY expires_at",
        MEMBER, Timestamp.from(from), Timestamp.from(to));
  }

  /** False when this stage was already sent for this term end. */
  public boolean recordReminder(UUID member, Instant expiresAt, String stage, Instant now) {
    return jdbc.update("INSERT INTO membership_expiry_reminders(member_account_id,expires_at,stage,sent_at) VALUES (?,?,?,?)"
        + " ON CONFLICT DO NOTHING", member.toString(), Timestamp.from(expiresAt), stage, Timestamp.from(now)) == 1;
  }

  /** Accounts whose membership is current and claimed (they can sign in and read messages). */
  public List<UUID> currentMemberAccounts(Instant now) {
    return jdbc.query("SELECT m.account_id FROM members m JOIN users u ON u.id=m.account_id"
            + " WHERE m.starts_at<=? AND m.expires_at>? AND m.deleted_at IS NULL AND u.status='ACTIVE'",
        (r, i) -> UUID.fromString(r.getString(1).strip()), Timestamp.from(now), Timestamp.from(now));
  }

  /**
   * Who an administration broadcast reaches (owner decision 2026-12-17): the accounts of {@link #currentMemberAccounts}
   * plus the ACTIVE family accounts, not removed, of those same holders. Only that message uses it: expiry reminders,
   * renewals and points events never reach a family account.
   */
  public List<UUID> currentBroadcastAccounts(Instant now) {
    Timestamp t = Timestamp.from(now);
    return jdbc.query("SELECT m.account_id FROM members m JOIN users u ON u.id=m.account_id"
            + " WHERE m.starts_at<=? AND m.expires_at>? AND m.deleted_at IS NULL AND u.status='ACTIVE'"
            + " UNION SELECT f.account_id FROM family_accounts f JOIN users fu ON fu.id=f.account_id"
            + " JOIN members m ON m.account_id=f.holder_account_id JOIN users u ON u.id=m.account_id"
            + " WHERE f.removed_at IS NULL AND fu.status='ACTIVE'"
            + " AND m.starts_at<=? AND m.expires_at>? AND m.deleted_at IS NULL AND u.status='ACTIVE'",
        (rs, i) -> UUID.fromString(rs.getString(1).strip()), t, t, t, t);
  }

  /** As {@link #currentMemberAccounts}, keeping only those whose card is assigned and not suspended. */
  public List<UUID> currentCardHolders(Instant now) {
    return jdbc.query("SELECT m.account_id FROM members m JOIN users u ON u.id=m.account_id"
            + " JOIN member_cards c ON c.member_account_id=m.account_id"
            + " WHERE m.starts_at<=? AND m.expires_at>? AND m.deleted_at IS NULL AND u.status='ACTIVE'"
            + " AND c.status='ASSIGNED'",
        (r, i) -> UUID.fromString(r.getString(1).strip()), Timestamp.from(now), Timestamp.from(now));
  }

  public Optional<Member> member(UUID account) {
    return first(jdbc.query("SELECT " + MEMBER_COLUMNS + " FROM members WHERE account_id=? AND " + NOT_DELETED,
        MEMBER, account.toString()));
  }

  /**
   * Orders changes of one membership. NO KEY UPDATE: rows referring to the member can still be written
   * meanwhile, so work that holds the account first (opening a support ticket) cannot deadlock with it.
   * The key columns are never changed.
   */
  public Optional<Member> memberForUpdate(UUID account) {
    return first(jdbc.query("SELECT " + MEMBER_COLUMNS + " FROM members WHERE account_id=? AND " + NOT_DELETED
            + " FOR NO KEY UPDATE",
        MEMBER, account.toString()));
  }

  public boolean isMember(UUID account) {
    return Boolean.TRUE.equals(jdbc.queryForObject("SELECT EXISTS(SELECT 1 FROM members WHERE account_id=? AND " + NOT_DELETED + ")",
        Boolean.class, account.toString()));
  }

  /** Whether the account was ever a member, deleted or not. */
  public boolean hasMemberRecord(UUID account) {
    return Boolean.TRUE.equals(jdbc.queryForObject("SELECT EXISTS(SELECT 1 FROM members WHERE account_id=?)", Boolean.class, account.toString()));
  }

  /** Exact match on the stored member number. */
  public Optional<UUID> accountByMemberNumber(String number) {
    return first(jdbc.query("SELECT account_id FROM members WHERE member_number=? AND " + NOT_DELETED,
        (r, i) -> UUID.fromString(r.getString(1).strip()), number));
  }

  /** Newest members whose number holds the text; a null filter keeps them all. */
  public List<Member> membersByNumber(String fragment, MemberFilter filter, Instant now, int limit) {
    var args = new ArrayList<Object>();
    args.add("%" + fragment.replaceAll("[^A-Za-z0-9-]", "") + "%");
    String kept = keeping(filter, now, args);
    args.add(limit);
    return jdbc.query("SELECT " + MEMBER_COLUMNS + " FROM members WHERE member_number ILIKE ? AND " + NOT_DELETED
        + kept + " ORDER BY created_at DESC LIMIT ?", MEMBER, args.toArray());
  }

  public List<Member> members(Collection<UUID> accounts) {
    if (accounts.isEmpty()) return List.of();
    var keys = accounts.stream().map(UUID::toString).distinct().toList();
    String marks = String.join(",", Collections.nCopies(keys.size(), "?"));
    return jdbc.query("SELECT " + MEMBER_COLUMNS + " FROM members WHERE account_id IN (" + marks + ") AND " + NOT_DELETED,
        MEMBER, keys.toArray());
  }

  /** The accounts' members that the filter keeps. */
  public List<Member> members(Collection<UUID> accounts, MemberFilter filter, Instant now) {
    if (accounts.isEmpty()) return List.of();
    var args = new ArrayList<Object>(accounts.stream().map(UUID::toString).distinct().toList());
    String marks = String.join(",", Collections.nCopies(args.size(), "?"));
    String kept = keeping(filter, now, args);
    return jdbc.query("SELECT " + MEMBER_COLUMNS + " FROM members WHERE account_id IN (" + marks + ") AND " + NOT_DELETED
        + kept, MEMBER, args.toArray());
  }

  /** The newest members that the filter keeps, however many joined after them. */
  public List<Member> recentMembers(MemberFilter filter, Instant now, int limit) {
    var args = new ArrayList<Object>();
    String kept = keeping(filter, now, args);
    args.add(limit);
    return jdbc.query("SELECT " + MEMBER_COLUMNS + " FROM members WHERE " + NOT_DELETED + kept
        + " ORDER BY created_at DESC LIMIT ?", MEMBER, args.toArray());
  }

  /** The condition of one filter, its arguments added to {@code args}; matches {@code Terms.state}. */
  private static String keeping(MemberFilter filter, Instant now, List<Object> args) {
    if (filter == null) return "";
    return switch (filter) {
      case ACTIVE -> {
        args.add(ts(now));
        yield " AND expires_at>?";
      }
      case EXPIRED -> {
        args.add(ts(now));
        yield " AND expires_at<=?";
      }
      case CARD_SUSPENDED -> " AND EXISTS (SELECT 1 FROM member_cards c"
          + " WHERE c.member_account_id=members.account_id AND c.status='SUSPENDED' AND c.replaced_at IS NULL)";
    };
  }

  public void updateTerm(UUID member, UUID plan, Instant expiresAt) {
    jdbc.update("UPDATE members SET plan_id=?,expires_at=? WHERE account_id=?", plan.toString(), ts(expiresAt), member.toString());
  }

  /** Null when the member never entered one or cleared it. */
  public LocalDate birthDate(UUID account) {
    var rows = jdbc.query("SELECT birth_date FROM members WHERE account_id=?",
        (r, i) -> r.getObject(1, LocalDate.class), account.toString());
    return rows.isEmpty() ? null : rows.getFirst();
  }

  public void updateBirthDate(UUID account, LocalDate birthDate) {
    jdbc.update("UPDATE members SET birth_date=? WHERE account_id=?", birthDate, account.toString());
  }

  /** Object key of the member's picture; null when there is none. */
  public String avatarKey(UUID account) {
    var rows = jdbc.query("SELECT avatar_key FROM members WHERE account_id=?",
        (r, i) -> r.getString(1), account.toString());
    return rows.isEmpty() ? null : rows.getFirst();
  }

  public void updateAvatarKey(UUID account, String key) {
    jdbc.update("UPDATE members SET avatar_key=? WHERE account_id=?", key, account.toString());
  }

  // ---- payments and audit ----

  public void insertPayment(Payment p) {
    jdbc.update("INSERT INTO membership_payments(" + PAYMENT_COLUMNS + ") VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)",
        p.id().toString(), p.requestId().toString(), p.member().toString(), p.planId().toString(), p.kind().name(),
        p.amount(), p.currency(), p.method().name(), p.reference(), ts(p.previousExpiresAt()), ts(p.newExpiresAt()),
        p.recordedBy().toString(), ts(p.createdAt()));
  }

  /** Serializes work on one client request id until the transaction ends (no row needed yet). */
  public void lockRequest(UUID request) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", request.toString());
  }

  public Optional<Payment> paymentByRequest(UUID request) {
    return first(jdbc.query("SELECT " + PAYMENT_COLUMNS + " FROM membership_payments WHERE request_id=?", PAYMENT, request.toString()));
  }

  public List<Payment> payments(UUID member) {
    return jdbc.query("SELECT " + PAYMENT_COLUMNS + " FROM membership_payments WHERE member_account_id=? ORDER BY created_at DESC",
        PAYMENT, member.toString());
  }

  public void event(UUID member, UUID actor, String action, Instant now) {
    jdbc.update("INSERT INTO membership_events(id,member_account_id,actor_id,action,created_at) VALUES (?,?,?,?,?)",
        UUID.randomUUID().toString(), member.toString(), actor.toString(), action, ts(now));
  }

  /** The reason is what staff typed for the action (V29); null when none was given. */
  public void event(UUID member, UUID actor, String action, String reason, Instant now) {
    jdbc.update("INSERT INTO membership_events(id,member_account_id,actor_id,action,reason,created_at) VALUES (?,?,?,?,?,?)",
        UUID.randomUUID().toString(), member.toString(), actor.toString(), action, reason, ts(now));
  }

  /** Part of deleting the member: the free text staff wrote may name people. */
  public void eraseEventReasons(UUID member) {
    jdbc.update("UPDATE membership_events SET reason=NULL WHERE member_account_id=? AND reason IS NOT NULL",
        member.toString());
  }

  /** When the member set the first PIN with the card; empty while unclaimed. */
  public Optional<Instant> claimedAt(UUID member) {
    return first(jdbc.query("SELECT created_at FROM membership_events WHERE member_account_id=? AND action='ACCOUNT_CLAIMED'"
        + " ORDER BY created_at LIMIT 1", (r, i) -> instant(r, 1), member.toString()));
  }

  /** How many events of one action the member has had after the given time. */
  public int eventsSince(UUID member, String action, Instant since) {
    return jdbc.queryForObject(
        "SELECT COUNT(*) FROM membership_events WHERE member_account_id=? AND action=? AND created_at>?",
        Integer.class, member.toString(), action, ts(since));
  }

  // ---- scan tokens ----

  /**
   * shownBy: the family account the token is issued to, or null for the card holder. A new token ends the
   * earlier unused token of the same person only, so the household's phones do not end each other's codes.
   */
  public void replaceScanToken(String digest, UUID member, UUID card, Instant now, Instant expires, UUID shownBy) {
    if (shownBy == null)
      jdbc.update("DELETE FROM member_scan_tokens WHERE member_account_id=? AND consumed_at IS NULL"
          + " AND shown_by_account_id IS NULL", member.toString());
    else
      jdbc.update("DELETE FROM member_scan_tokens WHERE member_account_id=? AND consumed_at IS NULL"
          + " AND shown_by_account_id=?", member.toString(), shownBy.toString());
    jdbc.update("INSERT INTO member_scan_tokens(token_digest,member_account_id,card_id,issued_at,expires_at,"
            + "shown_by_account_id) VALUES (?,?,?,?,?,?)",
        digest, member.toString(), card.toString(), ts(now), ts(expires), shownBy == null ? null : shownBy.toString());
  }

  /** Used or not: a removed family account leaves no token behind. */
  public void dropScanTokensShownBy(UUID familyAccount) {
    jdbc.update("DELETE FROM member_scan_tokens WHERE shown_by_account_id=?", familyAccount.toString());
  }

  /** Whose QR token this is, without locking it. */
  public Optional<UUID> scanTokenMember(String digest) {
    return first(jdbc.query("SELECT member_account_id FROM member_scan_tokens WHERE token_digest=?",
        (r, i) -> uuid(r, 1), digest));
  }

  /**
   * Marks an unused, unexpired QR token as used in one statement, so two scanners racing on the
   * same token cannot both succeed. Returns {member, card, family account it was issued to or null} or empty.
   */
  public Optional<UUID[]> consumeScanToken(String digest, Instant now) {
    var rows = jdbc.query(
        "UPDATE member_scan_tokens SET consumed_at=? WHERE token_digest=? AND consumed_at IS NULL AND expires_at>?"
            + " RETURNING member_account_id,card_id,shown_by_account_id",
        (r, i) -> new UUID[] {uuid(r, 1), uuid(r, 2), uuid(r, 3)}, ts(now), digest, ts(now));
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }

  public Optional<Card> card(UUID id) {
    return first(jdbc.query("SELECT " + CARD_COLUMNS + " FROM member_cards WHERE id=?", CARD, id.toString()));
  }

  public Optional<Card> cardByCode(String code) {
    return first(jdbc.query("SELECT " + CARD_COLUMNS + " FROM member_cards WHERE code=?", CARD, code));
  }

  public void dropScanTokens(UUID member) {
    jdbc.update("DELETE FROM member_scan_tokens WHERE member_account_id=? AND consumed_at IS NULL", member.toString());
  }

  // ---- offline card codes: the rest of this table is OfflineDeviceRepository's ----

  /** Card suspension and account deletion: the holder's phone and every family phone of the card. */
  public void dropOfflineDevices(UUID holder) {
    jdbc.update("DELETE FROM member_offline_devices WHERE holder_account_id=?", holder.toString());
  }

  /** A removed family account. */
  public void dropOfflineDevice(UUID account) {
    jdbc.update("DELETE FROM member_offline_devices WHERE account_id=?", account.toString());
  }

  // ---- account deletion ----

  /** Shared by work that must not overlap a deletion of the member; held until the transaction ends. */
  public void holdMember(UUID member) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock_shared(hashtextextended(?, 0))", memberLock(member));
  }

  /** Taken by the deletion: waits for every holder of {@link #holdMember} and blocks new ones. */
  public void lockMemberForErasure(UUID member) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", memberLock(member));
  }

  private static String memberLock(UUID member) {
    return "member-account:" + member;
  }

  /** Suspended and still bound to this member, so the printed card can never be sold or used again. */
  public void retireCard(UUID member, Instant now) {
    jdbc.update("UPDATE member_cards SET status='SUSPENDED',suspended_at=COALESCE(suspended_at,?) WHERE member_account_id=?",
        ts(now), member.toString());
  }

  /** Consumed tokens go too: nothing refers to them. */
  public void dropAllScanTokens(UUID member) {
    jdbc.update("DELETE FROM member_scan_tokens WHERE member_account_id=?", member.toString());
  }

  /** Ends the term now (an earlier end stays; the term check needs it after the start) and marks the row. */
  public void eraseMember(UUID member, Instant now) {
    if (jdbc.update("UPDATE members SET birth_date=NULL,avatar_key=NULL,"
            + "expires_at=GREATEST(starts_at + INTERVAL '1 microsecond', LEAST(expires_at, CAST(? AS timestamp))),"
            + "deleted_at=? WHERE account_id=? AND deleted_at IS NULL",
        ts(now), ts(now), member.toString()) != 1)
      throw new IllegalStateException("Membership was not erased");
  }

  // ---- mapping ----

  private static final RowMapper<Plan> PLAN = (r, i) -> new Plan(uuid(r, 1), r.getString(2), r.getLong(3),
      r.getString(4), r.getInt(5), r.getInt(6), r.getBoolean(7));
  private static final RowMapper<Member> MEMBER = (r, i) -> new Member(uuid(r, 1), r.getString(2), uuid(r, 3),
      instant(r, 4), instant(r, 5));
  private static final RowMapper<Card> CARD = (r, i) -> new Card(uuid(r, 1), r.getString(2), r.getString(3),
      CardStatus.valueOf(r.getString(4)), uuid(r, 5), instant(r, 6), instant(r, 7), instant(r, 8));
  private static final RowMapper<Payment> PAYMENT = (r, i) -> new Payment(uuid(r, 1), uuid(r, 2), uuid(r, 3),
      uuid(r, 4), PaymentKind.valueOf(r.getString(5)), r.getLong(6), r.getString(7),
      PaymentMethod.valueOf(r.getString(8)), r.getString(9), instant(r, 10), instant(r, 11), uuid(r, 12), instant(r, 13));

  private static UUID uuid(ResultSet r, int i) throws SQLException {
    String v = r.getString(i);
    return v == null ? null : UUID.fromString(v.strip());
  }

  private static Instant instant(ResultSet r, int i) throws SQLException {
    var v = r.getTimestamp(i);
    return v == null ? null : v.toInstant();
  }

  private static Timestamp ts(Instant v) {
    return v == null ? null : Timestamp.from(v);
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
