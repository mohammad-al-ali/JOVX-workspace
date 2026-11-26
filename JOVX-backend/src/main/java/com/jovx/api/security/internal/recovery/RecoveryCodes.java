package com.jovx.api.security.internal.recovery;

import com.jovx.api.security.api.IssuedRecoveryCode;
import java.security.SecureRandom;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.DelegatingPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * The stored recovery codes: at most one per account, kept only as a salted bcrypt hash. A code is about
 * 59 bits; a slow hash keeps guessing it from a leaked table out of reach, which a plain digest would not.
 * Every command joins the caller's transaction, which must already hold the account row.
 */
@Component
@Profile("local-postgres")
public class RecoveryCodes {
    static final String ISSUED = "RECOVERY_CODE_ISSUED";
    static final String ROTATED = "RECOVERY_CODE_ROTATED";
    static final String REVOKED = "RECOVERY_CODE_REVOKED";
    private static final SecureRandom RANDOM = new SecureRandom();
    private final JdbcTemplate jdbc;
    private final DataSource source;
    private final Clock clock;
    private final PasswordEncoder hashes;
    /** Compared against when there is nothing to compare, so that case costs the same work. */
    private final String decoy;

    @Autowired
    public RecoveryCodes(DataSource source, Clock clock) {
        this(source, clock, new DelegatingPasswordEncoder("bcrypt", Map.of("bcrypt", new BCryptPasswordEncoder(12))));
    }

    RecoveryCodes(DataSource source, Clock clock, PasswordEncoder hashes) {
        this.source = source; this.clock = clock; this.hashes = hashes; jdbc = new JdbcTemplate(source);
        decoy = hashes.encode(RecoveryCodeFormat.generate(RANDOM));
    }

    /** The first code of a member who has just claimed the account. */
    public IssuedRecoveryCode issue(UUID account) {
        return replace(account, ISSUED, null);
    }

    /** Stores a new code in place of any earlier one, with a clear failure counter. */
    IssuedRecoveryCode replace(UUID account, String action, UUID session) {
        transaction();
        String code = RecoveryCodeFormat.generate(RANDOM);
        jdbc.update("INSERT INTO identity_recovery_codes (account_id,code_hash,created_at,failed_attempts,locked_until)"
                + " VALUES (?,?,?,0,NULL) ON CONFLICT (account_id) DO UPDATE SET code_hash=EXCLUDED.code_hash,"
                + "created_at=EXCLUDED.created_at,failed_attempts=0,locked_until=NULL",
            account.toString(), hashes.encode(code), Timestamp.from(clock.instant()));
        audit(account, action, session);
        return new IssuedRecoveryCode(code);
    }

    /** Retires the account's code, if it has one. */
    public void revoke(UUID account) {
        transaction();
        if (jdbc.update("DELETE FROM identity_recovery_codes WHERE account_id=?", account.toString()) > 0)
            audit(account, REVOKED, null);
    }

    /** The account's code, locked until the transaction ends. */
    Optional<Stored> lock(UUID account) {
        transaction();
        return jdbc.query("SELECT code_hash,failed_attempts,locked_until FROM identity_recovery_codes WHERE account_id=? FOR UPDATE",
            (row, index) -> {
                Timestamp until = row.getTimestamp(3);
                return new Stored(row.getString(1), row.getInt(2), until == null ? null : until.toInstant());
            }, account.toString()).stream().findFirst();
    }

    /** Always one hash comparison: against the decoy when the code is malformed or nothing may be compared. */
    boolean matches(String canonicalCode, Stored stored) {
        boolean comparable = canonicalCode != null && stored != null;
        boolean equal = hashes.matches(comparable ? canonicalCode : "RC-0000-0000-0000", comparable ? stored.hash() : decoy);
        return comparable && equal;
    }

    void countFailure(UUID account, int attempts, Instant lockedUntil) {
        transaction();
        jdbc.update("UPDATE identity_recovery_codes SET failed_attempts=?,locked_until=? WHERE account_id=?",
            attempts, lockedUntil == null ? null : Timestamp.from(lockedUntil), account.toString());
    }

    /** No code, hash, PIN or typed identifier is ever recorded. */
    void audit(UUID account, String action, UUID session) {
        jdbc.update("INSERT INTO identity_auth_events (id,account_id,action,session_id,created_at) VALUES (?,?,?,?,?)",
            UUID.randomUUID().toString(), account == null ? null : account.toString(), action,
            session == null ? null : session.toString(), Timestamp.from(clock.instant()));
    }

    private void transaction() {
        if (!TransactionSynchronizationManager.hasResource(source))
            throw new IllegalStateException("Recovery code command requires its owner's transaction");
    }

    record Stored(String hash, int failed, Instant lockedUntil) {
        @Override public String toString() { return "Stored[redacted]"; }
    }
}
