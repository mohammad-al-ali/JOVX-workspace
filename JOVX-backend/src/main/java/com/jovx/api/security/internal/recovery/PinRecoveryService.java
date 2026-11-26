package com.jovx.api.security.internal.recovery;

import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.IssuedRecoveryCode;
import com.jovx.api.security.api.LoginEligibility;
import com.jovx.api.security.api.LoginIdentifier;
import com.jovx.api.security.api.OwnPinVerification;
import com.jovx.api.security.internal.accounts.InternationalPhone;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;
import com.jovx.api.security.internal.sessions.AuthFailure;
import com.jovx.api.security.internal.sessions.AuthSettings;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** A member's recovery code: replacing it while signed in, and resetting a forgotten PIN with it. */
public class PinRecoveryService {
    static final String SUCCESS = "PIN_RECOVERY_SUCCESS";
    static final String FAILURE = "PIN_RECOVERY_FAILURE";
    static final String LOCKED = "PIN_RECOVERY_LOCKED";
    private static final String MEMBER = "MEMBER";
    private final JdbcTemplate jdbc;
    private final TransactionTemplate tx;
    private final OwnPinVerification ownPin;
    private final ActorAccess actors;
    private final RecoveryCodes codes;
    private final SixDigitPinEncoder pins;
    private final Clock clock;
    private final AuthSettings settings;
    private final List<LoginEligibility> eligibility;
    private final List<LoginIdentifier> identifiers;

    public PinRecoveryService(DataSource source, OwnPinVerification ownPin, ActorAccess actors, RecoveryCodes codes,
        SixDigitPinEncoder pins, Clock clock, AuthSettings settings, List<LoginEligibility> eligibility,
        List<LoginIdentifier> identifiers) {
        jdbc = new JdbcTemplate(source); tx = new TransactionTemplate(new JdbcTransactionManager(source));
        this.ownPin = ownPin; this.actors = actors; this.codes = codes; this.pins = pins; this.clock = clock;
        this.settings = settings; this.eligibility = List.copyOf(eligibility); this.identifiers = List.copyOf(identifiers);
    }

    /**
     * Gives the signed-in member a new code and retires the earlier one. Calling it again (for example after
     * a lost answer) simply issues another one: the code is never stored in a form that could be replayed.
     */
    public IssuedRecoveryCode rotate(UUID account, UUID session, String currentPin) {
        // Its own transaction, so a wrong attempt is counted although this call fails.
        ownPin.verifyOwnPin(account, session, currentPin);
        return tx.execute(status -> {
            // Locks the account and refuses a session that ended since the PIN check.
            actors.requireRole(account, session, MEMBER);
            return codes.replace(account, RecoveryCodes.ROTATED, session);
        });
    }

    /**
     * Replaces a forgotten PIN: consumes the code, ends every session and returns the next code, all in one
     * transaction. Every refusal is the same {@code INVALID_RECOVERY} after one hash comparison, so it tells
     * nothing about the account. Wrong codes are counted per account, apart from the PIN login counter:
     * whoever knows a phone number can pause its recovery, but can never lock its owner out of signing in.
     */
    public IssuedRecoveryCode reset(String identifier, String typedCode, String newPin) {
        if (newPin == null || !newPin.matches("[0-9]{6}")) throw new AuthFailure(400, "INVALID_PIN");
        String code = RecoveryCodeFormat.normalize(typedCode);
        Optional<IssuedRecoveryCode> next = tx.execute(status -> attempt(identifier, code, newPin));
        // Thrown only here: the failure counter and audit must commit first.
        return next.orElseThrow(() -> new AuthFailure(400, "INVALID_RECOVERY"));
    }

    private Optional<IssuedRecoveryCode> attempt(String identifier, String code, String newPin) {
        // The account row lock makes attempts on one account run one after another, so a code works once
        // and parallel guesses cannot outrun the counter.
        Account account = find(identifier);
        // PENDING (unclaimed), SUSPENDED and DELETED accounts and every other role never recover this way.
        boolean candidate = account != null && MEMBER.equals(account.role()) && "ACTIVE".equals(account.status());
        RecoveryCodes.Stored stored = candidate ? codes.lock(account.id()).orElse(null) : null;
        Instant now = clock.instant();
        boolean paused = stored != null && stored.lockedUntil() != null && stored.lockedUntil().isAfter(now);
        boolean matches = codes.matches(code, paused ? null : stored);
        if (!matches || !eligible(account)) {
            String action = paused ? LOCKED : FAILURE;
            // A malformed code cannot be a guess, and a running pause is not extended.
            if (!matches && !paused && stored != null && code != null) {
                int attempts = (stored.lockedUntil() == null ? stored.failed() : 0) + 1;
                Instant lockedUntil = attempts >= settings.maxPinAttempts() ? now.plus(settings.pinLockDuration()) : null;
                codes.countFailure(account.id(), attempts, lockedUntil);
                if (lockedUntil != null) action = LOCKED;
            }
            codes.audit(account == null ? null : account.id(), action, null);
            return Optional.empty();
        }
        var at = Timestamp.from(now);
        jdbc.update("UPDATE users SET pin_hash=?,pin_changed_at=?,failed_pin_attempts=0,locked_until=NULL WHERE id=?",
            pins.encode(newPin), at, account.id().toString());
        jdbc.update("UPDATE identity_sessions SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL", at, account.id().toString());
        // Overwrites the row just compared: the used code stops working in the same commit.
        return Optional.of(codes.replace(account.id(), SUCCESS, null));
    }

    /** The same identifiers as sign-in: a phone number, or one an owning module resolves (a member number). */
    private Account find(String identifier) {
        String phone;
        try {
            phone = InternationalPhone.normalize(identifier);
        } catch (IllegalArgumentException ex) {
            for (var resolver : identifiers) {
                var id = resolver.accountFor(identifier);
                if (id.isPresent()) return account("a.id=?", id.get().toString());
            }
            return null;
        }
        return account("a.phone_e164=?", phone);
    }

    private Account account(String predicate, String value) {
        return jdbc.query("SELECT a.id,r.\"key\",a.status FROM users a JOIN roles r ON r.id=a.role_id WHERE " + predicate
                + " FOR UPDATE OF a",
            (row, index) -> new Account(UUID.fromString(row.getString(1)), row.getString(2), row.getString(3)), value)
            .stream().findFirst().orElse(null);
    }

    /** Reached with a null account only after a mismatch, which short-circuits the caller's condition. */
    private boolean eligible(Account account) {
        var policies = eligibility.stream().filter(p -> p.supports(account.role())).toList();
        return !policies.isEmpty() && policies.stream().allMatch(p -> p.allowed(account.id(), account.role()));
    }

    private record Account(UUID id, String role, String status) { }
}
