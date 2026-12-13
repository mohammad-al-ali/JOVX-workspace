package com.jovx.api.membership.repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** The single row of {@code membership_renewal_contact} (V38). */
@Repository
@Profile("local-postgres")
public class RenewalContactRepository {
  private final JdbcTemplate jdbc;

  public RenewalContactRepository(DataSource source) {
    this.jdbc = new JdbcTemplate(source);
  }

  public Optional<String> whatsappPhone() {
    return jdbc.query("SELECT whatsapp_phone FROM membership_renewal_contact WHERE id=1", (r, i) -> r.getString(1))
        .stream().filter(p -> p != null).findFirst();
  }

  public void saveWhatsappPhone(String phone, UUID actor, Instant now) {
    jdbc.update("UPDATE membership_renewal_contact SET whatsapp_phone=?,updated_by=?,updated_at=? WHERE id=1",
        phone, actor.toString(), Timestamp.from(now));
  }
}
