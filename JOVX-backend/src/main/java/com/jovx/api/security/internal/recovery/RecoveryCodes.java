package com.jovx.api.security.internal.recovery;

import com.jovx.api.security.api.IssuedRecoveryCode;
import java.security.SecureRandom;
import java.sql.Timestamp;
import java.time.Clock;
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
 * The stored recovery codes: at most one per account, kept only as a salted bcrypt hash. A member's first
 * code is the one printed with the card, which the seller types at the sale. A code is about
 * 59 bits; a slow hash keeps guessing it from a leaked table out of reach, which a plain digest would not.
 * Every write joins the caller's transaction, which must already hold the account row. Hashing is slow, so
 * the recovery routes prepare and compare outside any transaction and then write.
 */
@Component
@Profile("local-postgres")
public class RecoveryCodes {
    static final String ISSUED = "RECOVERY_CODE_ISSUED";
    static final String REGISTERED = "RECOVERY_CODE_REGISTERED";
    static final String ROTATED ="RECOVERY_CODE_ROTATED";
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
        return replace(account, prepare(), ISSUED, null);
    }

    /**
     * The hash of a code printed with a card and typed by the seller, in its canonical form. Slow: call it
     * before the transaction. Empty when what was typed cannot be a code.
     */
    public Optional<String> hashTyped(String typed) {
        return Optional.ofNullable(RecoveryCodeFormat.normalize(typed)).map(hashes::encode);
    }

    /** Stores the printed code of an account that was just created, so it has none yet. */
    public void register(UUID account, String hash) {
        transaction();
        jdbc.update("INSERT INTO identity_recovery_codes (account_id,code_hash,created_at) VALUES (?,?,?)",
            account.toString(), hash, Timestamp.from(clock.instant()));
        audit(account, REGISTERED, null);
    }

    /** True when the account has a code, whoever supplied it. */
    public boolean present(UUID account) {
        return hashOf(account).isPresent();
    }

    /** True when what was typed is the account's stored code. One hash comparison either way. */
    public boolean matchesTyped(UUID account, String typed) {
        return matches(RecoveryCodeFormat.normalize(typed), hashOf(account).orElse(null));
    }

    /** A new code and its hash, not yet stored. */
    Prepared prepare() {
        String code = RecoveryCodeFormat.generate(RANDOM);
        return new Prepared(code, hashes.encode(code));
    }

    /** Stores the prepared code in place of any earlier one. */
    IssuedRecoveryCode replace(UUID account, Prepared next, String action, UUID session) {
        transaction();
        jdbc.update("INSERT INTO identity_recovery_codes (account_id,code_hash,created_at) VALUES (?,?,?)"
                + " ON CONFLICT (account_id) DO UPDATE SET code_hash=EXCLUDED.code_hash,created_at=EXCLUDED.created_at",
            account.toString(), next.hash(), Timestamp.from(clock.instant()));
        audit(account, action, session);
        return new IssuedRecoveryCode(next.code());
    }

    /**
     * Consumes the compared code by putting the prepared one in its place. False, with nothing written, when
     * the stored code is no longer the compared one: used, rotated, revoked or erased meanwhile.
     */
    boolean swap(UUID account, String comparedHash, Prepared next) {
        transaction();
        return jdbc.update("UPDATE identity_recovery_codes SET code_hash=?,created_at=? WHERE account_id=? AND code_hash=?",
            next.hash(), Timestamp.from(clock.instant()), account.toString(), comparedHash) == 1;
    }

    /** Retires the account's code, if it has one. */
    public void revoke(UUID account) {
        transaction();
        if (jdbc.update("DELETE FROM identity_recovery_codes WHERE account_id=?", account.toString()) > 0)
            audit(account, REVOKED, null);
    }

    /** The account's stored hash, read without a lock. */
    Optional<String> hashOf(UUID account) {
        return jdbc.queryForList("SELECT code_hash FROM identity_recovery_codes WHERE account_id=?", String.class,
            account.toString()).stream().findFirst();
    }

    /** Always one hash comparison: against the decoy when the code is malformed or nothing may be compared. */
    boolean matches(String canonicalCode, String storedHash) {
        boolean comparable = canonicalCode != null && storedHash != null;
        boolean equal = hashes.matches(comparable ? canonicalCode : "RC-0000-0000-0000", comparable ? storedHash : decoy);
        return comparable && equal;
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

    record Prepared(String code, String hash) {
        @Override public String toString() { return "Prepared[redacted]"; }
    }
}
