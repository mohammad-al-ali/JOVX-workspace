package com.jovx.api.membership.repository;

import com.jovx.api.membership.model.OfflineCodes.OfflineDevice;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

/** The phone each member or family account enrolled for offline card codes (V29): one row per account. */
@Repository
@Profile("local-postgres")
public class OfflineDeviceRepository {
  private static final String COLUMNS = "account_id,holder_account_id,card_id,device_id,installation_digest,"
      + "session_id,secret_cipher,enrolled_at,last_contact_at,expires_at,last_step";
  private final JdbcTemplate jdbc;

  public OfflineDeviceRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  /**
   * The account's device, locked until the transaction ends. Enrolment and the report take it before they
   * lock the account itself, the order in which a scan reaches the two.
   */
  public Optional<OfflineDevice> ofAccountForUpdate(UUID account) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM member_offline_devices WHERE account_id=? FOR UPDATE", ROW,
        account.toString()));
  }

  /** Without locking: tells whose device a scanned code names. */
  public Optional<OfflineDevice> byDeviceId(String deviceId) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM member_offline_devices WHERE device_id=?", ROW, deviceId));
  }

  /** Locked until the transaction ends, so two scans of one code are judged one after the other. */
  public Optional<OfflineDevice> byDeviceIdForUpdate(String deviceId) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM member_offline_devices WHERE device_id=? FOR UPDATE", ROW,
        deviceId));
  }

  /** The account's only device from now on: the earlier one, its secret and its used steps are gone. */
  public void replace(OfflineDevice d) {
    jdbc.update("INSERT INTO member_offline_devices(" + COLUMNS + ") VALUES (?,?,?,?,?,?,?,?,?,?,NULL)"
            + " ON CONFLICT (account_id) DO UPDATE SET holder_account_id=EXCLUDED.holder_account_id,"
            + "card_id=EXCLUDED.card_id,device_id=EXCLUDED.device_id,installation_digest=EXCLUDED.installation_digest,"
            + "session_id=EXCLUDED.session_id,secret_cipher=EXCLUDED.secret_cipher,enrolled_at=EXCLUDED.enrolled_at,"
            + "last_contact_at=EXCLUDED.last_contact_at,expires_at=EXCLUDED.expires_at,last_step=NULL",
        d.account().toString(), d.holder().toString(), d.cardId().toString(), d.deviceId(), d.installationDigest(),
        d.sessionId().toString(), d.secretCipher(), Timestamp.from(d.enrolledAt()), Timestamp.from(d.lastContactAt()),
        Timestamp.from(d.expiresAt()));
  }

  /** The device was online now. False when the account's device is no longer this one. */
  public boolean contact(UUID account, String deviceId, Instant now, Instant expires) {
    return jdbc.update("UPDATE member_offline_devices SET last_contact_at=?,expires_at=? WHERE account_id=?"
        + " AND device_id=?", Timestamp.from(now), Timestamp.from(expires), account.toString(), deviceId) == 1;
  }

  /** Uses up the step and every earlier one. False when it, or a later one, was used already. */
  public boolean useStep(String deviceId, long step) {
    return jdbc.update("UPDATE member_offline_devices SET last_step=? WHERE device_id=?"
        + " AND (last_step IS NULL OR last_step<?)", step, deviceId, step) == 1;
  }

  private static final RowMapper<OfflineDevice> ROW = (r, i) -> new OfflineDevice(uuid(r, 1), uuid(r, 2), uuid(r, 3),
      r.getString(4).strip(), r.getString(5).strip(), uuid(r, 6), r.getString(7), r.getTimestamp(8).toInstant(),
      r.getTimestamp(9).toInstant(), r.getTimestamp(10).toInstant(),
      r.getObject(11) == null ? null : r.getLong(11));

  private static UUID uuid(ResultSet r, int i) throws SQLException {
    return UUID.fromString(r.getString(i).strip());
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
