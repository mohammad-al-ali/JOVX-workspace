package com.jovx.api.security.internal.accounts;

import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.security.api.MemberAccountErasure;
import java.security.SecureRandom;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.HexFormat;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Component
@Profile("local-postgres")
final class AccountErasure implements MemberAccountErasure, ErasedAccounts {
    /** The name every deleted account carries; the V21 constraint requires exactly this text. */
    static final String DELETED_NAME = "حساب محذوف";
    /** Never a valid encoder format, so a deleted account cannot authenticate. */
    static final String DELETED_PREFIX = "{deleted}";
    private static final SecureRandom RANDOM = new SecureRandom();
    private final JdbcTemplate jdbc;
    private final DataSource source;

    AccountErasure(DataSource source) {
        this.source = source; jdbc = new JdbcTemplate(source);
    }

    private void transaction() {
        if (!TransactionSynchronizationManager.hasResource(source))
            throw new IllegalStateException("Account erasure requires its owner's transaction");
    }

    /** NO KEY UPDATE: blocks sign-in and session checks, not foreign-key writes of work already running. */
    @Override public boolean lockForErasure(UUID account) {
        transaction();
        return !jdbc.queryForList("SELECT u.id FROM users u JOIN roles r ON r.id=u.role_id"
                + " WHERE u.id=? AND r.\"key\"='MEMBER' AND u.status<>'DELETED' FOR NO KEY UPDATE OF u",
            String.class, account.toString()).isEmpty();
    }

    @Override public void erase(UUID account, Instant now) {
        transaction();
        erase(jdbc, account, now, AccountRole.MEMBER);
    }

    /**
     * The same erasure for the roles the V27 constraint lets be deleted: a member or a family account.
     * The caller has checked that its transaction is open.
     */
    static void erase(JdbcTemplate jdbc, UUID account, Instant now, AccountRole role) {
        if (role != AccountRole.MEMBER && role != AccountRole.FAMILY_MEMBER)
            throw new IllegalArgumentException("Only member and family accounts can be erased");
        byte[] filler = new byte[24]; RANDOM.nextBytes(filler);
        var at = Timestamp.from(now);
        // Changing the phone (a unique column) takes the full row lock, which waits for those writes.
        int changed = jdbc.update("UPDATE users SET status='DELETED',name=?,phone_e164=NULL,pin_hash=?,pin_changed_at=?,"
                + "failed_pin_attempts=0,locked_until=NULL WHERE id=? AND status<>'DELETED'"
                + " AND role_id=(SELECT id FROM roles WHERE \"key\"=?)",
            DELETED_NAME, DELETED_PREFIX + HexFormat.of().formatHex(filler), at, account.toString(), role.name());
        if (changed != 1) throw new IllegalStateException("Only an account of that role can be erased, once");
        jdbc.update("UPDATE identity_sessions SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL", at, account.toString());
        jdbc.update("DELETE FROM user_permissions WHERE user_id=?", account.toString());
        jdbc.update("DELETE FROM identity_recovery_codes WHERE account_id=?", account.toString());
        jdbc.update("INSERT INTO identity_auth_events (id,account_id,action,session_id,created_at) VALUES (?,?,'ACCOUNT_DELETED',NULL,?)",
            UUID.randomUUID().toString(), account.toString(), at);
    }

    /** KEY SHARE is the lock a foreign key to the account takes anyway, only taken before the check. */
    @Override public boolean erased(UUID account) {
        transaction();
        return jdbc.queryForList("SELECT status FROM users WHERE id=? FOR KEY SHARE", String.class, account.toString())
            .contains("DELETED");
    }
}
