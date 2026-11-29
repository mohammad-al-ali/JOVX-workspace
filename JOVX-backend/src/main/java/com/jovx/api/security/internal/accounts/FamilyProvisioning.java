package com.jovx.api.security.internal.accounts;

import com.jovx.api.security.api.FamilyAccounts;
import java.time.Instant;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Component
@Profile("local-postgres")
final class FamilyProvisioning implements FamilyAccounts {
    private final JdbcTemplate jdbc;
    private final DataSource source;
    private final SixDigitPinEncoder encoder;

    FamilyProvisioning(DataSource source, SixDigitPinEncoder encoder) {
        this.source = source; this.encoder = encoder;
        jdbc = new JdbcTemplate(source);
    }

    private void transaction() {
        if (!TransactionSynchronizationManager.hasResource(source))
            throw new IllegalStateException("Family account command requires its owner's transaction");
    }

    public UUID create(String name, String inputPhone, String pin) {
        transaction();
        if (name == null || name.isBlank() || name.strip().length() > 200) throw new IllegalArgumentException("Name is required");
        SixDigitPinEncoder.validateForCreation(pin);
        String phone = InternationalPhone.normalize(inputPhone);
        UUID id = UUID.randomUUID();
        final int inserted;
        try {
            inserted = jdbc.update("INSERT INTO users (id,name,phone_e164,role_id,status,pin_hash) SELECT ?,?,?,id,'ACTIVE',? FROM roles WHERE \"key\"=?",
                id.toString(), name.strip(), phone, encoder.encode(pin), AccountRole.FAMILY_MEMBER.name());
        } catch (DuplicateKeyException ex) {
            throw new PhoneAlreadyRegistered();
        }
        // No row: the FAMILY_MEMBER role is missing (V27 not applied).
        if (inserted != 1) throw new IllegalStateException("Family account was not created");
        return id;
    }

    public boolean phoneMatches(UUID account, String inputPhone) {
        final String phone;
        try { phone = InternationalPhone.normalize(inputPhone); }
        catch (IllegalArgumentException ex) { return false; }
        // A deleted account has no phone.
        return jdbc.queryForList("SELECT phone_e164 FROM users WHERE id=?", String.class, account.toString()).contains(phone);
    }

    public void close(UUID account, Instant now) {
        transaction();
        AccountErasure.erase(jdbc, account, now, AccountRole.FAMILY_MEMBER);
    }
}
