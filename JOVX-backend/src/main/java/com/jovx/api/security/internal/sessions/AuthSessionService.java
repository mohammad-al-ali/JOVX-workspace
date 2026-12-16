package com.jovx.api.security.internal.sessions;

import com.jovx.api.security.api.CardSignIn;
import com.jovx.api.security.api.LoginEligibility;
import com.jovx.api.security.api.LoginIdentifier;
import com.jovx.api.security.api.LoginResult;
import com.jovx.api.security.api.LoginResult.AccountView;
import com.jovx.api.security.api.LoginResult.TokenPair;
import com.jovx.api.security.api.SignInListener;
import com.jovx.api.security.internal.accounts.InternationalPhone;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.transaction.support.TransactionTemplate;

public final class AuthSessionService implements com.jovx.api.security.api.AdministrationAccess, com.jovx.api.security.api.ActorAccess,
    com.jovx.api.security.api.OwnPinVerification, com.jovx.api.security.api.SessionStanding, CardSignIn {
    private final com.jovx.api.security.internal.roles.RoleStore roles;
    private final JdbcTemplate jdbc;
    private final TransactionTemplate tx;
    private final AuthenticationManager authentication;
    private final JwtEncoder signer;
    private final String issuer;
    private final String audience;
    private final Clock clock;
    private final AuthSettings settings;
    private final List<LoginEligibility> eligibility;
    private final List<LoginIdentifier> identifiers;
    private final PasswordEncoder pins;
    private final List<SignInListener> listeners;
    private static final Set<String> OWN_PIN_ROLES = Set.of("MEMBER", "PARTNER", "FAMILY_MEMBER");
    /** Never a phone, so the unknown-account PIN check never queries a user by it. */
    private static final String CARD_USERNAME = "card";
    private static final String CARD_AUDIT_SUFFIX = "_CARD";

    public AuthSessionService(DataSource source, AuthenticationManager authentication, JwtEncoder signer,
        String issuer, String audience, Clock clock, AuthSettings settings, List<LoginEligibility> eligibility,
        List<LoginIdentifier> identifiers, PasswordEncoder pins, List<SignInListener> listeners) {
        this.identifiers = List.copyOf(identifiers); this.listeners = List.copyOf(listeners);
        jdbc = new JdbcTemplate(source); roles = new com.jovx.api.security.internal.roles.RoleStore(source); tx = new TransactionTemplate(new JdbcTransactionManager(source));
        this.authentication = authentication; this.signer = signer; this.issuer = issuer; this.audience = audience;
        this.clock = clock; this.settings = settings; this.eligibility = List.copyOf(eligibility); this.pins = pins;
    }

    /** The identifier is a phone number, or another identifier an owning module resolves (a member number). */
    public LoginResult login(String identifier, String pin) {
        String normalized = null;
        try { normalized = InternationalPhone.normalize(identifier); }
        catch (IllegalArgumentException ex) { /* Not a phone: it may be a module identifier. */ }
        final String typedPhone = normalized;
        Outcome outcome = tx.execute(status -> {
            Account account = typedPhone != null ? byPhone(typedPhone) : byIdentifier(identifier);
            if (account == null) return unknownAccount(typedPhone != null ? typedPhone : String.valueOf(identifier), pin);
            return signIn(account, pin, "");
        });
        return outcome.unwrap(); // Failure counters/replay revocations must commit before throwing.
    }

    /** The card holder's account, found by the membership module: the same sign-in as by phone, audited as a card sign-in. */
    @Override public LoginResult signInWithCard(UUID accountId, String pin) {
        // Joining a caller's transaction would roll the failure counter back with it.
        if (org.springframework.transaction.support.TransactionSynchronizationManager.isActualTransactionActive())
            throw new IllegalStateException("Card sign-in must run outside a transaction");
        Outcome outcome = tx.execute(status -> {
            Account account = byId(accountId);
            // Only a MEMBER signs in with a card, whatever eligibility policies other roles have: any other role
            // fails like an unknown card, at the same cost, with no PIN check, counter or audit row.
            if (account == null || !"MEMBER".equals(account.role())) return unknownAccount(CARD_USERNAME, pin);
            return signIn(account, pin, CARD_AUDIT_SUFFIX);
        });
        return outcome.unwrap();
    }

    @Override public LoginResult rejectUnknownCard(String pin) {
        return unknownAccount(CARD_USERNAME, pin).unwrap();
    }

    /** An unknown or malformed identifier costs the same PIN check as a known one. */
    private Outcome unknownAccount(String username, String pin) {
        try { authentication.authenticate(UsernamePasswordAuthenticationToken.unauthenticated(username, pin)); }
        catch (org.springframework.security.authentication.AuthenticationServiceException ex) { throw ex; }
        catch (AuthenticationException ignored) { /* Keep Spring's unknown-user timing protection. */ }
        return Outcome.fail(AuthFailure.invalid());
    }

    /**
     * Everything after the account is found, shared by the phone and the card: role and status, lockout,
     * PIN check and counter, eligibility, session and tokens. Runs in the caller's transaction, with the
     * account row locked. {@code channel} only decorates the audit action ("" for phone, "_CARD").
     */
    private Outcome signIn(Account account, String pin, String channel) {
        if (!loginRole(account.role()) || !"ACTIVE".equals(account.status())) return Outcome.fail(AuthFailure.invalid());
        Instant now = clock.instant();
        if (account.lockedUntil() != null && account.lockedUntil().isAfter(now)) {
            return Outcome.fail(locked(now, account.lockedUntil()));
        }
        try { authentication.authenticate(UsernamePasswordAuthenticationToken.unauthenticated(account.phone(), pin)); }
        catch (org.springframework.security.authentication.AuthenticationServiceException ex) { throw ex; }
        catch (AuthenticationException ex) {
            int attempts = (account.lockedUntil() == null ? account.failed() : 0) + 1;
            Instant lockedUntil = attempts >= settings.maxPinAttempts() ? now.plus(settings.pinLockDuration()) : null;
            jdbc.update("UPDATE users SET failed_pin_attempts=?,locked_until=? WHERE id=?",
                attempts, timestamp(lockedUntil), account.id().toString());
            audit(account.id(), (lockedUntil == null ? "LOGIN_FAILURE" : "LOGIN_LOCKED") + channel, null);
            return Outcome.fail(lockedUntil == null ? AuthFailure.invalid() : locked(now, lockedUntil));
        }
        if (!eligible(account)) return Outcome.fail(AuthFailure.invalid());
        jdbc.update("UPDATE users SET failed_pin_attempts=0,locked_until=NULL WHERE id=?", account.id().toString());
        jdbc.update("UPDATE identity_sessions SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL", timestamp(now), account.id().toString());
        listeners.forEach(l -> l.signedIn(account.id()));
        UUID sessionId = UUID.randomUUID();
        Instant expires = now.plus(settings.refreshLifetime());
        jdbc.update("INSERT INTO identity_sessions (id,account_id,credential_tag,created_at,expires_at) VALUES (?,?,?,?,?)",
            sessionId.toString(), account.id().toString(), TokenSupport.digest(account.hash()), timestamp(now), timestamp(expires));
        LoginResult result = issue(account, sessionId, expires, now);
        audit(account.id(), "LOGIN_SUCCESS" + channel, sessionId);
        return Outcome.ok(result);
    }

    public LoginResult refresh(String token) {
        if (!TokenSupport.validRefresh(token)) throw AuthFailure.invalid();
        String digest = TokenSupport.digest(token);
        UUID accountId = locateRefreshAccount(digest);
        if (accountId == null) throw AuthFailure.invalid();
        Outcome outcome = tx.execute(status -> {
            Account account = byId(accountId);
            var tokens = jdbc.query("SELECT r.session_id,r.expires_at,r.consumed_at FROM identity_refresh_tokens r WHERE r.token_digest=? FOR UPDATE",
                (row, index) -> new RefreshRow(UUID.fromString(row.getString(1)), instant(row,2), instant(row,3)), digest);
            if (tokens.isEmpty()) return Outcome.fail(AuthFailure.invalid());
            RefreshRow refresh = tokens.getFirst();
            Session session = session(refresh.sessionId(), true);
            Instant now = clock.instant();
            if (!usable(account, session, now) || !refresh.expires().isAfter(now) || !eligible(account)) {
                revoke(refresh.sessionId(), now); return Outcome.fail(AuthFailure.invalid());
            }
            if (refresh.consumed() != null) {
                revoke(refresh.sessionId(), now);
                audit(accountId, "REFRESH_REPLAY", refresh.sessionId());
                return Outcome.fail(AuthFailure.invalid());
            }
            jdbc.update("UPDATE identity_refresh_tokens SET consumed_at=? WHERE token_digest=?", timestamp(now), digest);
            return Outcome.ok(issue(account, session.id(), session.expires(), now));
        });
        return outcome.unwrap();
    }

    public void logout(String token) {
        if (!TokenSupport.validRefresh(token)) return;
        String digest = TokenSupport.digest(token);
        UUID accountId = locateRefreshAccount(digest);
        if (accountId == null) return;
        tx.executeWithoutResult(status -> {
            byId(accountId); // Same account lock order as login/refresh.
            var ids = jdbc.query("SELECT session_id FROM identity_refresh_tokens WHERE token_digest=? FOR UPDATE",
                (row, index) -> UUID.fromString(row.getString(1)), digest);
            if (!ids.isEmpty()) { revoke(ids.getFirst(), clock.instant()); audit(accountId, "LOGOUT", ids.getFirst()); }
        });
    }

    public List<String> authorities(Jwt jwt) {
        final UUID id;
        final UUID sid;
        try { id = UUID.fromString(jwt.getSubject()); sid = UUID.fromString(jwt.getClaimAsString("sid")); }
        catch (RuntimeException ex) { throw AuthFailure.invalid(); }
        // A fresh DB read on every protected request; login lockout does not invalidate a valid session.
        Account account = account("a.id=?", id.toString(), false);
        Session session = session(sid, false);
        if (!usable(account, session, clock.instant()) || !id.equals(session.accountId())
            || !account.role().equals(jwt.getClaimAsString("role")) || !eligible(account)) throw AuthFailure.invalid();
        var result = new ArrayList<String>(); result.add("ROLE_" + account.role());
        result.addAll(roles.effectivePermissions(id));
        return List.copyOf(result);
    }

    public void requireRole(UUID accountId, UUID sessionId, String role) {
        Account account = byId(accountId);
        if (!usable(account, session(sessionId, false), clock.instant()) || !eligible(account)) throw AuthFailure.invalid();
        if (!role.equals(account.role())) throw new AuthFailure(403,"FORBIDDEN");
    }

    public void requirePermission(UUID accountId, UUID sessionId, String permission) {
        Account account = byId(accountId);
        if (!usable(account, session(sessionId, false), clock.instant()) || !eligible(account)) throw AuthFailure.invalid();
        if (!roles.effectivePermissions(accountId).contains(permission)) throw new AuthFailure(403,"FORBIDDEN");
    }

    @Override public void require(UUID accountId, UUID sessionId, String permission) {
        Account account = byId(accountId);
        if (!usable(account, session(sessionId, false), clock.instant()) || !eligible(account)) throw AuthFailure.invalid();
        if ("SUPER_ADMIN".equals(account.role())) return;
        if (!"ADMIN".equals(account.role()) || !roles.effectivePermissions(accountId).contains(permission))
            throw new AuthFailure(403,"FORBIDDEN");
    }

    @Override public void requireAny(UUID accountId, UUID sessionId, Set<String> permissions) {
        Account account = byId(accountId);
        if (!usable(account, session(sessionId, false), clock.instant()) || !eligible(account)) throw AuthFailure.invalid();
        if ("SUPER_ADMIN".equals(account.role())) return;
        if (!"ADMIN".equals(account.role()) || roles.effectivePermissions(accountId).stream().noneMatch(permissions::contains))
            throw new AuthFailure(403,"FORBIDDEN");
    }

    /**
     * Approved for PARTNER, for FAMILY_MEMBER whose first PIN the card holder chose (owner decision
     * 2026-11-30) and for MEMBER (owner decision 2026-12-08): verify the current PIN, store the new one and
     * end every session.
     */
    public void changeOwnPin(UUID accountId, UUID sessionId, String currentPin, String newPin) {
        if (newPin == null || !newPin.matches("[0-9]{6}")) throw new AuthFailure(400, "INVALID_PIN");
        // Input validation like the check above (a weak PIN is PIN_TOO_WEAK): before anything is read, compared or counted.
        SixDigitPinEncoder.validateForCreation(newPin);
        Outcome outcome = tx.execute(status -> {
            Account account = byId(accountId);
            Instant now = clock.instant();
            if (!usable(account, session(sessionId, false), now) || !eligible(account)) return Outcome.fail(AuthFailure.invalid());
            if (!OWN_PIN_ROLES.contains(account.role())) return Outcome.fail(new AuthFailure(403, "FORBIDDEN"));
            if (account.lockedUntil() != null && account.lockedUntil().isAfter(now)) return Outcome.fail(locked(now, account.lockedUntil()));
            if (!pins.matches(currentPin, account.hash())) {
                // Same counter as login so the change form cannot be used to guess PINs; the session stays valid.
                int attempts = (account.lockedUntil() == null ? account.failed() : 0) + 1;
                Instant lockedUntil = attempts >= settings.maxPinAttempts() ? now.plus(settings.pinLockDuration()) : null;
                jdbc.update("UPDATE users SET failed_pin_attempts=?,locked_until=? WHERE id=?", attempts, timestamp(lockedUntil), account.id().toString());
                audit(account.id(), "PIN_CHANGE_FAILURE", sessionId);
                return Outcome.fail(lockedUntil == null ? new AuthFailure(400, "CURRENT_PIN_INCORRECT") : locked(now, lockedUntil));
            }
            if (pins.matches(newPin, account.hash())) return Outcome.fail(new AuthFailure(400, "PIN_UNCHANGED"));
            jdbc.update("UPDATE users SET pin_hash=?,pin_changed_at=?,failed_pin_attempts=0,locked_until=NULL WHERE id=?",
                pins.encode(newPin), timestamp(now), account.id().toString());
            jdbc.update("UPDATE identity_sessions SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL", timestamp(now), account.id().toString());
            audit(account.id(), "PIN_CHANGED", sessionId);
            return Outcome.ok(null);
        });
        outcome.unwrap(); // Failure counters must commit before throwing.
    }

    /** Same lockout counter as login and the PIN change; a refused attempt is committed before it is thrown. */
    @Override public void verifyOwnPin(UUID accountId, UUID sessionId, String pin) {
        // Joining a caller's transaction would roll the failure counter back with it.
        if (org.springframework.transaction.support.TransactionSynchronizationManager.isActualTransactionActive())
            throw new IllegalStateException("PIN verification must run outside a transaction");
        if (pin == null || !pin.matches("[0-9]{6}")) throw new AuthFailure(400, "INVALID_PIN");
        Outcome outcome = tx.execute(status -> {
            Account account = byId(accountId);
            Instant now = clock.instant();
            if (!usable(account, session(sessionId, false), now) || !eligible(account)) return Outcome.fail(AuthFailure.invalid());
            if (account.lockedUntil() != null && account.lockedUntil().isAfter(now)) return Outcome.fail(locked(now, account.lockedUntil()));
            if (!pins.matches(pin, account.hash())) {
                int attempts = (account.lockedUntil() == null ? account.failed() : 0) + 1;
                Instant lockedUntil = attempts >= settings.maxPinAttempts() ? now.plus(settings.pinLockDuration()) : null;
                jdbc.update("UPDATE users SET failed_pin_attempts=?,locked_until=? WHERE id=?", attempts, timestamp(lockedUntil), account.id().toString());
                audit(account.id(), lockedUntil == null ? "PIN_VERIFY_FAILURE" : "PIN_VERIFY_LOCKED", sessionId);
                return Outcome.fail(lockedUntil == null ? new AuthFailure(400, "CURRENT_PIN_INCORRECT") : locked(now, lockedUntil));
            }
            jdbc.update("UPDATE users SET failed_pin_attempts=0,locked_until=NULL WHERE id=?", account.id().toString());
            return Outcome.ok(null);
        });
        outcome.unwrap(); // Failure counters must commit before throwing.
    }

    /** {@link #usable} without the end date and without locking: a session nobody withdrew still stands. */
    @Override public boolean ended(UUID accountId, UUID sessionId) {
        if (accountId == null || sessionId == null) return true;
        Account account = account("a.id=?", accountId.toString(), false);
        Session session = session(sessionId, false);
        return account == null || session == null || !loginRole(account.role()) || !"ACTIVE".equals(account.status())
            || !session.accountId().equals(account.id()) || session.revoked() != null
            || !session.credentialTag().equals(TokenSupport.digest(account.hash())) || !eligible(account);
    }

    private LoginResult issue(Account account, UUID sid, Instant absoluteExpiry, Instant now) {
        Instant accessExpiry = now.plus(settings.accessLifetime());
        if (accessExpiry.isAfter(absoluteExpiry)) accessExpiry = absoluteExpiry;
        String refresh = TokenSupport.freshRefresh();
        jdbc.update("INSERT INTO identity_refresh_tokens (token_digest,session_id,created_at,expires_at) VALUES (?,?,?,?)",
            TokenSupport.digest(refresh), sid.toString(), timestamp(now), timestamp(absoluteExpiry));
        var claims = JwtClaimsSet.builder().issuer(issuer).audience(List.of(audience)).subject(account.id().toString())
            .issuedAt(now).notBefore(now).expiresAt(accessExpiry).id(UUID.randomUUID().toString())
            .claim("sid", sid.toString()).claim("role", account.role()).claim("token_use", "access").build();
        String access = signer.encode(JwtEncoderParameters.from(JwsHeader.with(SignatureAlgorithm.RS256).build(), claims)).getTokenValue();
        return new LoginResult(true, new AccountView(account.id(), account.role()),
            new TokenPair(access, refresh, Duration.between(now, accessExpiry).toSeconds(), accessExpiry.getEpochSecond(), "bearer", absoluteExpiry));
    }

    /** A role can log in only when a registered LoginEligibility policy supports it. */
    private boolean loginRole(String role) {
        return eligibility.stream().anyMatch(p -> p.supports(role));
    }
    private boolean eligible(Account account) {
        if (account == null) return false;
        var policies = eligibility.stream().filter(p -> p.supports(account.role())).toList();
        return !policies.isEmpty() && policies.stream().allMatch(p -> p.allowed(account.id(), account.role()));
    }
    private boolean usable(Account account, Session session, Instant now) {
        return account != null && session != null && loginRole(account.role()) && "ACTIVE".equals(account.status())
            && session.accountId().equals(account.id()) && session.revoked() == null && session.expires().isAfter(now)
            && session.credentialTag().equals(TokenSupport.digest(account.hash()));
    }
    private UUID locateRefreshAccount(String digest) {
        var ids = jdbc.query("SELECT s.account_id FROM identity_refresh_tokens r JOIN identity_sessions s ON s.id=r.session_id WHERE r.token_digest=?",
            (row,index) -> UUID.fromString(row.getString(1)), digest);
        return ids.isEmpty() ? null : ids.getFirst();
    }
    private void revoke(UUID sid, Instant now) { jdbc.update("UPDATE identity_sessions SET revoked_at=? WHERE id=? AND revoked_at IS NULL", timestamp(now), sid.toString()); }
    private void audit(UUID id, String action, UUID sid) {
        jdbc.update("INSERT INTO identity_auth_events (id,account_id,action,session_id,created_at) VALUES (?,?,?,?,?)",
            UUID.randomUUID().toString(), id == null ? null : id.toString(), action, sid == null ? null : sid.toString(), timestamp(clock.instant()));
    }
    private Account byPhone(String phone) { return account("a.phone_e164=?", phone, true); }
    private Account byIdentifier(String identifier) {
        for (var resolver : identifiers) {
            var id = resolver.accountFor(identifier);
            if (id.isPresent()) return byId(id.get());
        }
        return null;
    }
    private Account byId(UUID id) { return account("a.id=?", id.toString(), true); }
    private Account account(String predicate, String value, boolean lock) {
        var rows = jdbc.query("SELECT a.id,a.phone_e164,r.\"key\",a.status,a.failed_pin_attempts,a.locked_until,a.pin_hash FROM users a JOIN roles r ON r.id=a.role_id WHERE " + predicate + (lock ? " FOR UPDATE" : ""),
            (row,index) -> new Account(UUID.fromString(row.getString(1)),row.getString(2),row.getString(3),row.getString(4),row.getInt(5),instant(row,6),row.getString(7)),value);
        return rows.isEmpty() ? null : rows.getFirst();
    }
    private Session session(UUID id, boolean lock) {
        var rows = jdbc.query("SELECT id,account_id,credential_tag,expires_at,revoked_at FROM identity_sessions WHERE id=?" + (lock ? " FOR UPDATE" : ""),
            (row,index) -> new Session(UUID.fromString(row.getString(1)),UUID.fromString(row.getString(2)),row.getString(3),instant(row,4),instant(row,5)),id.toString());
        return rows.isEmpty() ? null : rows.getFirst();
    }
    private static AuthFailure locked(Instant now, Instant until) { return new AuthFailure(423,"ACCOUNT_LOCKED",Math.max(1,Duration.between(now,until).toSeconds()+1)); }
    private static Timestamp timestamp(Instant value) { return value == null ? null : Timestamp.from(value); }
    private static Instant instant(ResultSet row, int index) throws SQLException { var value=row.getTimestamp(index); return value == null ? null : value.toInstant(); }
    private record Account(UUID id,String phone,String role,String status,int failed,Instant lockedUntil,String hash) { @Override public String toString(){return "Account[redacted]";} }
    private record Session(UUID id,UUID accountId,String credentialTag,Instant expires,Instant revoked) { }
    private record RefreshRow(UUID sessionId,Instant expires,Instant consumed) { }
    private record Outcome(LoginResult value,AuthFailure failure) {
        static Outcome ok(LoginResult value){return new Outcome(value,null);} static Outcome fail(AuthFailure failure){return new Outcome(null,failure);}
        LoginResult unwrap(){if(failure!=null)throw failure;return value;}
    }
}
