package com.jovx.api.membership.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.dto.OfflineCodeDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.model.OfflineCodes;
import com.jovx.api.membership.model.OfflineCodes.OfflineDevice;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.membership.repository.OfflineDeviceRepository;
import com.jovx.api.security.api.ActionLimits;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.SessionStanding;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Arrays;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The card code a phone makes without a connection (owner decisions 2026-11-30). The phone enrols while
 * online and receives a secret; from then on it makes a new code every time step, and the server judges
 * each code when a partner scans it.
 *
 * <p>One phone per account: a new enrolment replaces the earlier one. The enrolment belongs to the sign-in
 * that made it, so signing out, signing in elsewhere, a changed or reset PIN and a closed account end it
 * without anything being written here. Codes stop {@code validity} after the phone last reported, and never
 * work past the end of the membership it knew then.
 */
@Service
@Profile("local-postgres")
public class OfflineCodeService {
  static final int MAX_ENROLMENTS = 10;
  static final Duration ENROLMENT_WINDOW = Duration.ofHours(24);
  static final int MAX_CONTACTS = 120;
  static final Duration CONTACT_WINDOW = Duration.ofHours(1);
  static final String NOT_CONFIGURED = "OFFLINE_CODE_NOT_CONFIGURED";
  static final String NOT_ENROLLED = "OFFLINE_DEVICE_NOT_ENROLLED";
  private static final SecureRandom RANDOM = new SecureRandom();
  private final OfflineDeviceRepository devices;
  private final MembershipRepository repository;
  private final FamilyAccountRepository families;
  private final OfflineCodeCipher cipher;
  private final ActorAccess actors;
  private final SessionStanding sessions;
  private final ActionLimits limits;
  private final MembershipNotices notices;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final Duration step;
  private final int skewSteps;
  private final Duration validity;

  public OfflineCodeService(
      OfflineDeviceRepository devices, MembershipRepository repository, FamilyAccountRepository families,
      OfflineCodeCipher cipher, ActorAccess actors, SessionStanding sessions, ActionLimits limits,
      MembershipNotices notices, @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock,
      @Value("${jovx.membership.offline-code.step:30s}") Duration step,
      @Value("${jovx.membership.offline-code.skew-steps:1}") int skewSteps,
      @Value("${jovx.membership.offline-code.validity:7d}") Duration validity) {
    if (step.toSeconds() < 10 || step.toSeconds() > 300 || skewSteps < 0 || skewSteps > 4
        || validity.isNegative() || validity.isZero())
      throw new IllegalArgumentException("Offline code settings out of range");
    this.devices = devices; this.repository = repository; this.families = families; this.cipher = cipher;
    this.actors = actors; this.sessions = sessions; this.limits = limits; this.notices = notices; this.tx = tx;
    this.clock = clock; this.step = step; this.skewSteps = skewSteps; this.validity = validity;
  }

  /**
   * Makes this phone the account's only one and answers its secret, this once. Safe to repeat: every call
   * enrols again, and whatever was answered before stops working. The limit counts per sign-in, so that
   * somebody else's sign-in cannot use up the account's enrolments.
   */
  public EnrolledDevice enrol(UUID actor, UUID sid, String role, EnrolDeviceRequest r) {
    requireConfigured();
    long wait = limits.reserve("offline-device:" + actor + ":" + sid, MAX_ENROLMENTS, ENROLMENT_WINDOW);
    if (wait > 0) throw DomainException.rateLimited("RATE_LIMITED", wait);
    return tx.execute(s -> {
      Presented p = presented(actor, sid, role);
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      byte[] id = new byte[OfflineCodes.DEVICE_ID_BYTES];
      RANDOM.nextBytes(id);
      String deviceId = HexFormat.of().formatHex(id);
      byte[] secret = new byte[OfflineCodes.SECRET_BYTES];
      RANDOM.nextBytes(secret);
      String installation = MemberSelfService.digest(r.installationId().toString());
      boolean samePhone = p.device().filter(d -> d.installationDigest().equals(installation)).isPresent();
      Instant expires = expiry(now, p.member());
      devices.replace(new OfflineDevice(actor, p.holder(), p.card().id(), deviceId, installation, sid,
          cipher.seal(secret, binding(deviceId, actor, p.holder(), p.card().id())), now, now, expires, null));
      repository.event(p.holder(), actor, "OFFLINE_DEVICE_ENROLLED", now);
      // The same installation signing in again is not news; any other phone is (owner decision 2026-11-30).
      if (!samePhone) notices.offlineDeviceEnrolled(actor, now);
      var answer = new EnrolledDevice(deviceId, Base64.getUrlEncoder().withoutPadding().encodeToString(secret),
          (int) step.toSeconds(), now, expires);
      Arrays.fill(secret, (byte) 0);
      return answer;
    });
  }

  /**
   * The phone is online: its codes work for another {@code validity}, and it learns the server's time.
   * Repeating it changes nothing but the dates. NOT_ENROLLED tells the app to enrol again: the account's
   * phone is another one by now, another sign-in enrolled it, or its secret no longer opens (a changed
   * environment key).
   */
  public DeviceStatus contact(UUID actor, UUID sid, String role, DeviceContactRequest r) {
    requireConfigured();
    long wait = limits.reserve("offline-contact:" + actor, MAX_CONTACTS, CONTACT_WINDOW);
    if (wait > 0) throw DomainException.rateLimited("RATE_LIMITED", wait);
    return tx.execute(s -> {
      Presented p = presented(actor, sid, role);
      Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
      // Only the sign-in that enrolled the phone renews it, and only for the card it was enrolled with.
      OfflineDevice device = p.device()
          .filter(d -> d.deviceId().equals(r.deviceId()) && d.sessionId().equals(sid)
              && d.holder().equals(p.holder()) && d.cardId().equals(p.card().id()))
          .orElseThrow(() -> fail(Kind.CONFLICT, NOT_ENROLLED));
      var secret = open(device).orElseThrow(() -> fail(Kind.CONFLICT, NOT_ENROLLED));
      Arrays.fill(secret, (byte) 0);
      Instant expires = expiry(now, p.member());
      if (!devices.contact(actor, r.deviceId(), now, expires)) throw fail(Kind.CONFLICT, NOT_ENROLLED);
      return new DeviceStatus(r.deviceId(), (int) step.toSeconds(), now, expires);
    });
  }

  /**
   * Judges a scanned code inside the caller's transaction and uses it up. Empty, with nothing said about
   * why, when the code is malformed or forged, outside the accepted time steps, used before (it or a later
   * one), of a phone that reported too long ago, was replaced or whose sign-in ended, of a removed family
   * account, or of a card that is no longer the holder's. Returns {holder, card, family account or null}.
   */
  Optional<UUID[]> consume(String code, Instant now) {
    var parsed = OfflineCodes.parse(code);
    if (parsed.isEmpty() || !cipher.configured()) return Optional.empty();
    var claim = parsed.get();
    // Proven before anything is locked: a made-up code that names a real phone holds nobody up.
    var seen = devices.byDeviceId(claim.deviceId()).filter(d -> genuine(d, claim));
    if (seen.isEmpty()) return Optional.empty();
    if (Math.abs(claim.step() - OfflineCodes.step(now, step)) > skewSteps) return Optional.empty();
    // The member is held before the device row is locked: a deletion takes them in that order too.
    repository.holdMember(seen.get().holder());
    // Read again under the lock: an enrolment that replaced the phone has committed by now, and every
    // enrolment makes a new device id and a new sealed secret.
    var locked = devices.byDeviceIdForUpdate(claim.deviceId())
        .filter(d -> d.secretCipher().equals(seen.get().secretCipher()) && d.account().equals(seen.get().account())
            && d.sessionId().equals(seen.get().sessionId()));
    if (locked.isEmpty()) return Optional.empty();
    OfflineDevice device = locked.get();
    // After the row lock, so that a sign-out which committed while this scan waited for the row is seen. It
    // reads the account without locking it: the scan row written next references that account, and an
    // enrolment locks the device row before the account.
    if (sessions.ended(device.account(), device.sessionId())) return Optional.empty();
    if (!now.isBefore(device.expiresAt())) return Optional.empty();
    boolean family = !device.account().equals(device.holder());
    if (family && !families.currentHolder(device.account()).filter(device.holder()::equals).isPresent())
      return Optional.empty();
    if (!devices.useStep(device.deviceId(), claim.step())) return Optional.empty();
    return Optional.of(new UUID[] {device.holder(), device.cardId(), family ? device.account() : null});
  }

  private boolean genuine(OfflineDevice device, OfflineCodes.Claim claim) {
    var secret = open(device);
    if (secret.isEmpty()) return false;
    boolean matches = OfflineCodes.matches(secret.get(), claim);
    Arrays.fill(secret.get(), (byte) 0);
    return matches;
  }

  private Optional<byte[]> open(OfflineDevice d) {
    return cipher.open(d.secretCipher(), binding(d.deviceId(), d.account(), d.holder(), d.cardId()));
  }

  /** What a sealed secret is tied to: all of it must still be what the row says. */
  private static String binding(String deviceId, UUID account, UUID holder, UUID card) {
    return deviceId + "|" + account + "|" + holder + "|" + card;
  }

  private Instant expiry(Instant now, Member member) {
    Instant byContact = now.plus(validity);
    return byContact.isBefore(member.expiresAt()) ? byContact : member.expiresAt();
  }

  private void requireConfigured() {
    if (!cipher.configured()) throw fail(Kind.UNAVAILABLE, NOT_CONFIGURED);
  }

  private record Presented(UUID holder, Member member, Card card, Optional<OfflineDevice> device) {}

  /**
   * Whose card the account shows, with the checks of the online QR token ({@link MemberSelfService#scanToken}),
   * and the account's device row, locked. Lock order: the holder's membership (as card suspension and family
   * removal take it before they drop device rows), then the device row, then the account itself. A scan
   * locks the device row and then touches the account (the scan row references it), so the account must
   * never be locked first here.
   */
  private Presented presented(UUID actor, UUID sid, String role) {
    boolean family = FamilyAccessPolicy.ROLE.equals(role);
    if (!family && !"MEMBER".equals(role)) throw fail(Kind.FORBIDDEN, "FORBIDDEN");
    UUID holder = family
        ? families.currentHolder(actor).orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"))
        : actor;
    Optional<Member> membership = repository.memberForUpdate(holder);
    Optional<OfflineDevice> device = devices.ofAccountForUpdate(actor);
    actors.requireRole(actor, sid, role);
    Member m = membership.orElseThrow(() -> fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND"));
    // Read again under the lock: a removal that held the membership first has committed by now.
    if (family && !families.currentHolder(actor).filter(holder::equals).isPresent())
      throw fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND");
    if (Terms.state(clock.instant(), m.expiresAt()) != MembershipState.ACTIVE)
      throw fail(Kind.CONFLICT, "MEMBERSHIP_EXPIRED");
    Card card = repository.cardOf(holder).filter(c -> c.status() == CardStatus.ASSIGNED)
        .orElseThrow(() -> fail(Kind.CONFLICT, "CARD_NOT_ACTIVE"));
    return new Presented(holder, m, card, device);
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
