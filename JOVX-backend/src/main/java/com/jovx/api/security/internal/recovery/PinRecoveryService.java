package com.jovx.api.security.internal.recovery;

import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.IssuedRecoveryCode;
import com.jovx.api.security.api.LoginEligibility;
import com.jovx.api.security.api.LoginIdentifier;
import com.jovx.api.security.api.OwnPinVerification;
import com.jovx.api.security.internal.accounts.InternationalPhone;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;
import com.jovx.api.security.internal.sessions.AttemptLimiter;
import com.jovx.api.security.internal.sessions.AuthFailure;
import com.jovx.api.security.internal.sessions.AuthSettings;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.util.List;
import java.util.Locale;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.Semaphore;
import java.util.concurrent.TimeUnit;
import javax.sql.DataSource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** A member's recovery code: replacing it while signed in, and resetting a forgotten PIN with it. */
public class PinRecoveryService {
    static final String SUCCESS = "PIN_RECOVERY_SUCCESS";
    static final String FAILURE = "PIN_RECOVERY_FAILURE";
    static final String LOCKED = "PIN_RECOVERY_LOCKED";
    /**
     * Attempts on one account from all addresses together; with a code that is never used up, this ceiling
     * and the one per address are what bound guessing. One address sustains 20 an hour, so keeping it full
     * takes about ten; even kept full all year it allows under 2 million guesses against about 8e17 codes.
     */
    static final int ACCOUNT_CEILING = 200;
    static final Duration ACCOUNT_WINDOW = Duration.ofHours(1);
    static final int ROTATIONS = 5;
    static final Duration ROTATION_WINDOW = Duration.ofHours(1);
    /** Resets hashing at once: half the default connection pool, and a bounded share of the processors. */
    private static final int HASHING_PERMITS = 2;
    private static final Duration PERMIT_WAIT = Duration.ofSeconds(1);
    private static final int BUSY_RETRY_SECONDS = 2;
    private static final String MEMBER = "MEMBER";
    /** Read instead of a missing account, so every identifier costs the same queries. */
    private static final UUID NOBODY = new UUID(0, 0);
    private final JdbcTemplate jdbc;
    private final TransactionTemplate tx;
    private final OwnPinVerification ownPin;
    private final ActorAccess actors;
    private final RecoveryCodes codes;
    private final SixDigitPinEncoder pins;
    private final Clock clock;
    private final AuthSettings settings;
    private final AttemptLimiter attempts;
    private final List<LoginEligibility> eligibility;
    private final List<LoginIdentifier> identifiers;
    private final Semaphore hashing;
    private final Duration permitWait;

    public PinRecoveryService(DataSource source, OwnPinVerification ownPin, ActorAccess actors, RecoveryCodes codes,
        SixDigitPinEncoder pins, Clock clock, AuthSettings settings, AttemptLimiter attempts,
        List<LoginEligibility> eligibility, List<LoginIdentifier> identifiers) {
        this(source, ownPin, actors, codes, pins, clock, settings, attempts, eligibility, identifiers,
            HASHING_PERMITS, PERMIT_WAIT);
    }

    PinRecoveryService(DataSource source, OwnPinVerification ownPin, ActorAccess actors, RecoveryCodes codes,
        SixDigitPinEncoder pins, Clock clock, AuthSettings settings, AttemptLimiter attempts,
        List<LoginEligibility> eligibility, List<LoginIdentifier> identifiers, int permits, Duration permitWait) {
        jdbc = new JdbcTemplate(source); tx = new TransactionTemplate(new JdbcTransactionManager(source));
        this.ownPin = ownPin; this.actors = actors; this.codes = codes; this.pins = pins; this.clock = clock;
        this.settings = settings; this.attempts = attempts; this.eligibility = List.copyOf(eligibility);
        this.identifiers = List.copyOf(identifiers); this.hashing = new Semaphore(permits, true); this.permitWait = permitWait;
    }

    /**
     * Gives the signed-in member a new code and retires the earlier one. Calling it again (for example after
     * a lost answer) simply issues another one: the code is never stored in a form that could be replayed.
     * Each member has a few calls an hour.
     */
    public IssuedRecoveryCode rotate(UUID account, UUID session, String currentPin) {
        long retry = attempts.reserve("recovery-rotation:" + account, ROTATIONS, ROTATION_WINDOW);
        if (retry > 0) throw new AuthFailure(429, "RATE_LIMITED", retry);
        // Its own transaction, so a wrong attempt is counted although this call fails.
        ownPin.verifyOwnPin(account, session, currentPin);
        var next = codes.prepare();
        return tx.execute(status -> {
            // Locks the account and refuses a session that ended since the PIN check.
            actors.requireRole(account, session, MEMBER);
            return codes.replace(account, next, RecoveryCodes.ROTATED, session);
        });
    }

    /**
     * Replaces a forgotten PIN and ends every session. The code stays valid (owner decision 2026-12-08: it
     * is printed with the card, so the member has no other), and the answer repeats it in canonical form only
     * because app versions from before that decision expect a code there. Every
     * refusal is the same {@code INVALID_RECOVERY} after one hash comparison, whether or not the identifier
     * exists. No lock or database connection is held while hashing, so requests for one account do not queue
     * behind each other; only a few requests hash at once and the rest get {@code RECOVERY_BUSY}.
     *
     * <p>Attempts are counted apart from the PIN login counter, per account and client address with a higher
     * ceiling per account: guessing never locks anyone out of signing in, and one address cannot pause the
     * owner's recovery from another.
     */
    public IssuedRecoveryCode reset(String identifier, String typedCode, String newPin, String clientAddress) {
        if (newPin == null || !newPin.matches("[0-9]{6}")) throw new AuthFailure(400, "INVALID_PIN");
        String code = RecoveryCodeFormat.normalize(typedCode);
        // A weak new PIN is answered only after the code was compared and the attempt counted, and the same
        // whether the code was right (see attempt), so the refusal is neither a way round the check nor an oracle.
        AuthFailure weak = AuthFailure.weakPinOrNull(newPin);
        // Before anything is read or counted: a busy answer says nothing and costs the caller no attempt.
        if (!acquire()) throw new AuthFailure(503, "RECOVERY_BUSY", BUSY_RETRY_SECONDS);
        try {
            return attempt(identifier, code, newPin, weak, clientAddress)
                .orElseThrow(() -> new AuthFailure(400, "INVALID_RECOVERY"));
        } finally {
            hashing.release();
        }
    }

    private Optional<IssuedRecoveryCode> attempt(String identifier, String code, String newPin, AuthFailure weak,
        String clientAddress) {
        Account account = find(identifier);
        String subject = account != null ? account.id().toString() : unknown(identifier);
        String fromHere = "recovery-source:" + subject + "|" + clientAddress;
        String fromAnywhere = "recovery-account:" + subject;
        // Reserved before comparing, so parallel guesses cannot outrun the count. A malformed code cannot be
        // a guess. A refused address takes nothing from the account's ceiling.
        boolean paused = code != null
            && (attempts.reserve(fromHere, settings.maxPinAttempts(), settings.pinLockDuration()) > 0
                || attempts.reserve(fromAnywhere, ACCOUNT_CEILING, ACCOUNT_WINDOW) > 0);
        // PENDING (unclaimed), SUSPENDED and DELETED accounts and every other role never recover this way.
        boolean candidate = account != null && account.recoverable();
        String stored = codes.hashOf(candidate ? account.id() : NOBODY).orElse(null);
        String compared = candidate && !paused ? stored : null;
        boolean proven = codes.matches(code, compared) && eligible(account);
        // A weak PIN is never stored: the attempt stays counted and audited like any other that changed nothing.
        if (proven && weak == null) {
            String pinHash = pins.encode(newPin);
            boolean done = tx.execute(status -> {
                // Both may have changed while hashing: look again under the account's lock.
                Account current = locked(account.id());
                if (current == null || !current.recoverable() || !codes.stillStored(account.id(), compared)) return false;
                var at = Timestamp.from(clock.instant());
                jdbc.update("UPDATE users SET pin_hash=?,pin_changed_at=?,failed_pin_attempts=0,locked_until=NULL WHERE id=?",
                    pinHash, at, account.id().toString());
                jdbc.update("UPDATE identity_sessions SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL", at, account.id().toString());
                codes.audit(account.id(), SUCCESS, null);
                attempts.release(fromHere);
                attempts.release(fromAnywhere);
                return true;
            });
            if (done) return Optional.of(new IssuedRecoveryCode(code));
        }
        codes.audit(account == null ? null : account.id(), paused ? LOCKED : FAILURE, null);
        if (weak != null) throw weak;
        return Optional.empty();
    }

    private boolean acquire() {
        try {
            return hashing.tryAcquire(permitWait.toMillis(), TimeUnit.MILLISECONDS);
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            return false;
        }
    }

    /** The same identifiers as sign-in: a phone number, or one an owning module resolves (a member number). */
    private Account find(String identifier) {
        String phone;
        try {
            phone = InternationalPhone.normalize(identifier);
        } catch (IllegalArgumentException ex) {
            UUID id = identifiers.stream().map(r -> r.accountFor(identifier)).flatMap(Optional::stream).findFirst().orElse(NOBODY);
            return account("a.id=?", id.toString(), "");
        }
        return account("a.phone_e164=?", phone, "");
    }

    /** What an identifier without an account is counted under, so it is limited like any other. */
    private static String unknown(String identifier) {
        try { return "unknown:" + InternationalPhone.normalize(identifier); }
        catch (IllegalArgumentException ex) { return "unknown:" + String.valueOf(identifier).strip().toUpperCase(Locale.ROOT); }
    }

    private Account locked(UUID id) {
        return account("a.id=?", id.toString(), " FOR UPDATE OF a");
    }

    private Account account(String predicate, String value, String lock) {
        return jdbc.query("SELECT a.id,r.\"key\",a.status FROM users a JOIN roles r ON r.id=a.role_id WHERE " + predicate + lock,
            (row, index) -> new Account(UUID.fromString(row.getString(1)), row.getString(2), row.getString(3)), value)
            .stream().findFirst().orElse(null);
    }

    /** Reached only with a matching code, which an account that does not exist cannot have. */
    private boolean eligible(Account account) {
        var policies = eligibility.stream().filter(p -> p.supports(account.role())).toList();
        return !policies.isEmpty() && policies.stream().allMatch(p -> p.allowed(account.id(), account.role()));
    }

    private record Account(UUID id, String role, String status) {
        boolean recoverable() { return MEMBER.equals(role) && "ACTIVE".equals(status); }
    }
}
