package com.jovx.api.notifications.repository;

import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.model.NotificationModels.*;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalTime;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

/**
 * Module-owned tables: device_tokens, notifications and their outbox and events, mutes, members' push
 * settings, per-kind switches, admin_messages.
 */
@Repository
@Profile("local-postgres")
public final class NotificationRepository {
  private static final JsonMapper JSON = JsonMapper.builder().build();
  private static final TypeReference<Map<String, String>> MAP = new TypeReference<>() {};
  private final JdbcTemplate jdbc;

  public NotificationRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  // ---- settings ----

  public Optional<EventSetting> setting(String kind) {
    return first(jdbc.query("SELECT kind,audience,enabled FROM notification_event_settings WHERE kind=?", SETTING, kind));
  }

  public List<EventSetting> settings() {
    return jdbc.query("SELECT kind,audience,enabled FROM notification_event_settings ORDER BY audience,kind", SETTING);
  }

  public boolean updateSetting(String kind, boolean enabled, UUID actor, Instant now) {
    return jdbc.update("UPDATE notification_event_settings SET enabled=?,updated_by=?,updated_at=? WHERE kind=?",
        enabled, actor.toString(), ts(now), kind) == 1;
  }

  // ---- inbox and outbox ----

  public void insert(Notification n) {
    jdbc.update("INSERT INTO notifications(id,account_id,kind,title,body,data,created_at) VALUES (?,?,?,?,?,?::jsonb,?)",
        n.id().toString(), n.accountId().toString(), n.kind(), n.title(), n.body(), JSON.writeValueAsString(n.data()),
        ts(n.createdAt()));
    jdbc.update("INSERT INTO notification_outbox(notification_id,status,attempts,next_attempt_at,updated_at)"
        + " VALUES (?,'PENDING',0,?,?)", n.id().toString(), ts(n.createdAt()), ts(n.createdAt()));
  }

  public List<Notification> inbox(UUID account, int offset, int limit) {
    return jdbc.query("SELECT id,account_id,kind,title,body,data::text,created_at,read_at FROM notifications"
            + " WHERE account_id=? ORDER BY created_at DESC,id DESC OFFSET ? LIMIT ?",
        NOTIFICATION, account.toString(), Math.max(0, offset), Math.max(1, Math.min(limit, 100)));
  }

  /** Newest first within the week; a null {@code before} starts at the newest. */
  public List<Notification> week(UUID account, Week week, Cursor before, int limit) {
    var sql = "SELECT id,account_id,kind,title,body,data::text,created_at,read_at FROM notifications"
        + " WHERE account_id=? AND created_at>=? AND created_at<?";
    var arguments = new ArrayList<Object>(List.of(account.toString(), ts(week.start()), ts(week.end())));
    if (before != null) {
      sql += " AND (created_at<? OR (created_at=? AND id<?))";
      Collections.addAll(arguments, ts(before.createdAt()), ts(before.createdAt()), before.id().toString());
    }
    arguments.add(limit);
    return jdbc.query(sql + " ORDER BY created_at DESC,id DESC LIMIT ?", NOTIFICATION, arguments.toArray());
  }

  public Unread unreadSummary(UUID account) {
    return jdbc.queryForObject("SELECT COUNT(*),COUNT(*) FILTER (WHERE kind=?),COUNT(*) FILTER (WHERE kind IN (?,?))"
            + " FROM notifications WHERE account_id=? AND read_at IS NULL",
        (r, i) -> new Unread(r.getLong(1), r.getLong(2), r.getLong(3)),
        Notifier.SUPPORT_REPLY, Notifier.MEMBER_MESSAGE, Notifier.ADMIN_MESSAGE, account.toString());
  }

  /** Unread replies about one ticket raised no later than {@code upTo}; a null {@code upTo} means all. */
  public void markSupportRepliesRead(UUID account, UUID ticket, Instant upTo, Instant now) {
    var sql = "UPDATE notifications SET read_at=? WHERE account_id=? AND read_at IS NULL AND kind=?"
        + " AND data->>'ticketId'=?";
    var arguments = new ArrayList<Object>(
        List.of(ts(now), account.toString(), Notifier.SUPPORT_REPLY, ticket.toString()));
    if (upTo != null) {
      sql += " AND created_at<=?";
      arguments.add(ts(upTo));
    }
    jdbc.update(sql, arguments.toArray());
  }

  public long unread(UUID account) {
    return jdbc.queryForObject("SELECT COUNT(*) FROM notifications WHERE account_id=? AND read_at IS NULL",
        Long.class, account.toString());
  }

  public boolean markRead(UUID account, UUID id, Instant now) {
    return jdbc.update("UPDATE notifications SET read_at=COALESCE(read_at,?) WHERE id=? AND account_id=?",
        ts(now), id.toString(), account.toString()) == 1;
  }

  public void markAllRead(UUID account, Instant now) {
    jdbc.update("UPDATE notifications SET read_at=? WHERE account_id=? AND read_at IS NULL", ts(now), account.toString());
  }

  // ---- events (removed with their notification by the V24 cascade) ----

  /** Whether the account is the recipient; if so the row cannot be deleted until the transaction ends. */
  public boolean holdOwned(UUID account, UUID id) {
    return !jdbc.queryForList("SELECT id FROM notifications WHERE id=? AND account_id=? FOR KEY SHARE", String.class,
        id.toString(), account.toString()).isEmpty();
  }

  /** The first report of a type wins; a repeat changes nothing. */
  public void recordEvent(UUID notification, EventType type, String metadataJson, Instant now) {
    jdbc.update("INSERT INTO notification_events(notification_id,event_type,metadata,occurred_at)"
            + " VALUES (?,?,?::jsonb,?) ON CONFLICT (notification_id,event_type) DO NOTHING",
        notification.toString(), type.name(), metadataJson, ts(now));
  }

  /** type → events of notifications created since {@code since}. */
  public Map<EventType, Long> eventCounts(Instant since) {
    var result = new EnumMap<EventType, Long>(EventType.class);
    jdbc.query("SELECT e.event_type,COUNT(*) FROM notification_events e JOIN notifications n ON n.id=e.notification_id"
            + " WHERE n.created_at>=? GROUP BY e.event_type",
        (org.springframework.jdbc.core.RowCallbackHandler) r ->
            result.put(EventType.valueOf(r.getString(1)), r.getLong(2)), ts(since));
    return result;
  }

  /**
   * Due rows, locked so parallel dispatchers never send the same notification twice. A cancellation request,
   * which has a deadline, goes first; administration messages, which may go to everyone at once, go last, so
   * they never hold back a receipt or a reply.
   */
  public List<Pending> lockDue(Instant now, int limit) {
    return jdbc.query("SELECT o.notification_id,n.account_id,n.kind,n.title,n.body,n.data::text,o.attempts,o.last_error,n.read_at IS NOT NULL"
            + " FROM notification_outbox o JOIN notifications n ON n.id=o.notification_id"
            + " WHERE o.status='PENDING' AND o.next_attempt_at<=? ORDER BY CASE WHEN n.kind=? THEN 0 WHEN n.kind IN (?,?) THEN 2 ELSE 1 END,"
            + "o.next_attempt_at LIMIT ? FOR UPDATE OF o SKIP LOCKED",
        (r, i) -> new Pending(uuid(r, 1), uuid(r, 2), r.getString(3), r.getString(4), r.getString(5),
            map(r.getString(6)), r.getInt(7), r.getString(8), r.getBoolean(9)),
        ts(now), Notifier.SALE_CANCEL_REQUESTED, Notifier.MEMBER_MESSAGE, Notifier.ADMIN_MESSAGE, limit);
  }

  public void finish(UUID notification, OutboxStatus status, int attempts, String error, Instant now) {
    jdbc.update("UPDATE notification_outbox SET status=?,attempts=?,last_error=?,updated_at=? WHERE notification_id=?",
        status.name(), attempts, error, ts(now), notification.toString());
  }

  public void retryLater(UUID notification, int attempts, Instant next, String error, Instant now) {
    jdbc.update("UPDATE notification_outbox SET attempts=?,next_attempt_at=?,last_error=?,updated_at=? WHERE notification_id=?",
        attempts, ts(next), error, ts(now), notification.toString());
  }

  /** Waits until {@code next} without using up an attempt. */
  public void defer(UUID notification, Instant next, String reason, Instant now) {
    jdbc.update("UPDATE notification_outbox SET next_attempt_at=?,last_error=?,updated_at=? WHERE notification_id=?",
        ts(next), reason, ts(now), notification.toString());
  }

  /**
   * Makes the account's pushes deferred for {@code reason} due again. Rows a dispatcher holds right now are
   * skipped rather than waited for.
   */
  public void releaseDeferred(UUID account, String reason, Instant now) {
    jdbc.update("UPDATE notification_outbox SET next_attempt_at=?,updated_at=? WHERE notification_id IN"
            + " (SELECT o.notification_id FROM notification_outbox o JOIN notifications n ON n.id=o.notification_id"
            + " WHERE n.account_id=? AND o.status='PENDING' AND o.last_error=? AND o.next_attempt_at>?"
            + " FOR UPDATE OF o SKIP LOCKED)",
        ts(now), ts(now), account.toString(), reason, ts(now));
  }

  // ---- members' push settings ----

  public Optional<PushSettings> pushSettings(UUID account) {
    return first(jdbc.query("SELECT offers,partners,prizes,store,savings,orders,support,quiet_enabled,quiet_start,"
        + "quiet_end FROM notification_push_settings WHERE account_id=?", PUSH_SETTINGS, account.toString()));
  }

  public void savePushSettings(UUID account, PushSettings s, Instant now) {
    jdbc.update("INSERT INTO notification_push_settings(account_id,offers,partners,prizes,store,savings,orders,support,"
            + "quiet_enabled,quiet_start,quiet_end,updated_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)"
            + " ON CONFLICT (account_id) DO UPDATE SET offers=EXCLUDED.offers,partners=EXCLUDED.partners,"
            + "prizes=EXCLUDED.prizes,store=EXCLUDED.store,savings=EXCLUDED.savings,orders=EXCLUDED.orders,"
            + "support=EXCLUDED.support,quiet_enabled=EXCLUDED.quiet_enabled,quiet_start=EXCLUDED.quiet_start,"
            + "quiet_end=EXCLUDED.quiet_end,updated_at=EXCLUDED.updated_at",
        account.toString(), s.offers(), s.partners(), s.prizes(), s.store(), s.savings(), s.orders(), s.support(),
        s.quietHours().enabled(), s.quietHours().start(), s.quietHours().end(), ts(now));
  }

  // ---- mutes (push only; the inbox keeps everything) ----

  public boolean muted(UUID account, String kind) {
    return Boolean.TRUE.equals(jdbc.queryForObject(
        "SELECT EXISTS(SELECT 1 FROM notification_mutes WHERE account_id=? AND kind=?)", Boolean.class,
        account.toString(), kind));
  }

  public Set<String> mutedKinds(UUID account) {
    return new HashSet<>(jdbc.queryForList("SELECT kind FROM notification_mutes WHERE account_id=?", String.class,
        account.toString()));
  }

  public void setMuted(UUID account, String kind, boolean muted, Instant now) {
    if (muted)
      jdbc.update("INSERT INTO notification_mutes(account_id,kind,updated_at) VALUES (?,?,?) ON CONFLICT DO NOTHING",
          account.toString(), kind, ts(now));
    else jdbc.update("DELETE FROM notification_mutes WHERE account_id=? AND kind=?", account.toString(), kind);
  }

  // ---- monitoring and retention ----

  /** status → count for notifications created since {@code since}. */
  public Map<String, Long> outboxCounts(Instant since) {
    var result = new HashMap<String, Long>();
    jdbc.query("SELECT o.status,COUNT(*) FROM notification_outbox o JOIN notifications n ON n.id=o.notification_id"
            + " WHERE n.created_at>=? GROUP BY o.status",
        (org.springframework.jdbc.core.RowCallbackHandler) r -> result.put(r.getString(1), r.getLong(2)), ts(since));
    return result;
  }

  public int purgeBefore(Instant cutoff) {
    jdbc.update("DELETE FROM notification_outbox WHERE notification_id IN (SELECT id FROM notifications WHERE created_at<?)",
        ts(cutoff));
    return jdbc.update("DELETE FROM notifications WHERE created_at<?", ts(cutoff));
  }

  // ---- account deletion ----

  /** Outbox first, in the dispatcher's lock order (outbox row, then device token). */
  public void eraseAccount(UUID account) {
    jdbc.update("DELETE FROM notification_outbox WHERE notification_id IN (SELECT id FROM notifications WHERE account_id=?)",
        account.toString());
    jdbc.update("DELETE FROM notifications WHERE account_id=?", account.toString());
    jdbc.update("DELETE FROM device_tokens WHERE account_id=?", account.toString());
    jdbc.update("DELETE FROM notification_mutes WHERE account_id=?", account.toString());
    jdbc.update("DELETE FROM notification_push_settings WHERE account_id=?", account.toString());
    jdbc.update("DELETE FROM account_languages WHERE account_id=?", account.toString());
  }

  // ---- language ----

  public Optional<Locale> language(UUID account) {
    return jdbc.queryForList("SELECT language FROM account_languages WHERE account_id=?", String.class,
        account.toString()).stream().findFirst().map(Locale::forLanguageTag);
  }

  public void saveLanguage(UUID account, String language, Instant now) {
    jdbc.update("INSERT INTO account_languages(account_id,language,updated_at) VALUES (?,?,?)"
        + " ON CONFLICT (account_id) DO UPDATE SET language=EXCLUDED.language,updated_at=EXCLUDED.updated_at",
        account.toString(), language, ts(now));
  }

  // ---- devices ----

  /** The latest registration replaces everything kept about the token, including what it leaves out. */
  public void saveToken(UUID account, String token, Platform platform, String appVersion, String locale, Instant now) {
    jdbc.update("INSERT INTO device_tokens(token,account_id,platform,app_version,locale,updated_at)"
            + " VALUES (?,?,?,?,?,?) ON CONFLICT (token) DO UPDATE SET account_id=EXCLUDED.account_id,"
            + "platform=EXCLUDED.platform,app_version=EXCLUDED.app_version,locale=EXCLUDED.locale,"
            + "updated_at=EXCLUDED.updated_at",
        token, account.toString(), platform.name(), appVersion, locale, ts(now));
  }

  public void deleteToken(UUID account, String token) {
    jdbc.update("DELETE FROM device_tokens WHERE token=? AND account_id=?", token, account.toString());
  }

  /** Every phone of the account. */
  public void deleteTokens(UUID account) {
    jdbc.update("DELETE FROM device_tokens WHERE account_id=?", account.toString());
  }

  public void forgetToken(String token) {
    jdbc.update("DELETE FROM device_tokens WHERE token=?", token);
  }

  public List<String> tokens(UUID account) {
    return jdbc.queryForList("SELECT token FROM device_tokens WHERE account_id=? ORDER BY updated_at DESC LIMIT 10",
        String.class, account.toString());
  }

  // ---- administration messages ----

  public Optional<Integer> messageRecipients(UUID requestId) {
    return first(jdbc.queryForList("SELECT recipients FROM admin_messages WHERE request_id=?", Integer.class,
        requestId.toString()));
  }

  public void insertMessage(UUID id, UUID requestId, MessageAudience audience, UUID partner, String title, String body,
      int recipients, UUID actor, Instant now) {
    jdbc.update("INSERT INTO admin_messages(id,request_id,audience,partner_id,title,body,recipients,sent_by,created_at)"
            + " VALUES (?,?,?,?,?,?,?,?,?)",
        id.toString(), requestId.toString(), audience.name(), partner == null ? null : partner.toString(), title, body,
        recipients, actor.toString(), ts(now));
  }

  public List<SentMessage> messages(int limit) {
    return jdbc.query("SELECT id,audience,partner_id,title,body,recipients,created_at FROM admin_messages"
            + " ORDER BY created_at DESC,id DESC LIMIT ?",
        (r, i) -> new SentMessage(uuid(r, 1), MessageAudience.valueOf(r.getString(2)), uuid(r, 3), r.getString(4),
            r.getString(5), r.getInt(6), instant(r, 7)),
        limit);
  }

  /** Serializes retries of one message request. */
  public void lockRequest(UUID requestId) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", requestId.toString());
  }

  // ---- mapping ----

  private static final RowMapper<EventSetting> SETTING = (r, i) ->
      new EventSetting(r.getString(1), Audience.valueOf(r.getString(2)), r.getBoolean(3));
  private static final RowMapper<PushSettings> PUSH_SETTINGS = (r, i) -> new PushSettings(r.getBoolean(1),
      r.getBoolean(2), r.getBoolean(3), r.getBoolean(4), r.getBoolean(5), r.getBoolean(6), r.getBoolean(7),
      new QuietHours(r.getBoolean(8), r.getObject(9, LocalTime.class), r.getObject(10, LocalTime.class)));
  private static final RowMapper<Notification> NOTIFICATION = (r, i) -> new Notification(uuid(r, 1), uuid(r, 2),
      r.getString(3), r.getString(4), r.getString(5), map(r.getString(6)), instant(r, 7), instant(r, 8));

  private static Map<String, String> map(String json) {
    return json == null || json.isBlank() ? Map.of() : JSON.readValue(json, MAP);
  }

  private static UUID uuid(ResultSet r, int column) throws SQLException {
    String v = r.getString(column);
    return v == null ? null : UUID.fromString(v.trim());
  }

  private static Instant instant(ResultSet r, int column) throws SQLException {
    Timestamp v = r.getTimestamp(column);
    return v == null ? null : v.toInstant();
  }

  private static Timestamp ts(Instant v) {
    return v == null ? null : Timestamp.from(v);
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
