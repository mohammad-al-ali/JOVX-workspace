package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.startsWith;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberScans.ScannedMember;
import com.jovx.api.membership.dto.OfflineCodeDtos.*;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.model.OfflineCodes;
import com.jovx.api.membership.model.OfflineCodes.OfflineDevice;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.membership.repository.OfflineDeviceRepository;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.security.api.ActionLimits;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.SessionStanding;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Enrolment, the report that keeps a phone alive, and how a scanned offline code is judged: clock
 * difference, replay, the 7 days, and everything that ends an enrolment.
 */
class OfflineCodeServiceTest {
  private static final Instant START = Instant.parse("2026-11-30T09:00:10Z");
  private static final Duration STEP = Duration.ofSeconds(30);

  /** The table, in memory, with the rules its SQL has. */
  static class Devices {
    final Map<UUID, OfflineDevice> rows = new HashMap<>();
    final OfflineDeviceRepository repository = mock(OfflineDeviceRepository.class);

    Devices() {
      when(repository.ofAccountForUpdate(any())).thenAnswer(i -> Optional.ofNullable(rows.get(i.<UUID>getArgument(0))));
      when(repository.byDeviceId(any())).thenAnswer(i -> byDeviceId(i.getArgument(0)));
      when(repository.byDeviceIdForUpdate(any())).thenAnswer(i -> byDeviceId(i.getArgument(0)));
      doAnswer(i -> rows.put(i.<OfflineDevice>getArgument(0).account(), i.getArgument(0)))
          .when(repository).replace(any());
      when(repository.contact(any(), any(), any(), any())).thenAnswer(i -> {
        var d = rows.get(i.<UUID>getArgument(0));
        if (d == null || !d.deviceId().equals(i.getArgument(1))) return false;
        rows.put(d.account(), new OfflineDevice(d.account(), d.holder(), d.cardId(), d.deviceId(),
            d.installationDigest(), d.sessionId(), d.secretCipher(), d.enrolledAt(), i.getArgument(2),
            i.getArgument(3), d.lastStep()));
        return true;
      });
      when(repository.useStep(any(), anyLong())).thenAnswer(i -> {
        var d = byDeviceId(i.getArgument(0)).orElse(null);
        long step = i.getArgument(1);
        if (d == null || (d.lastStep() != null && d.lastStep() >= step)) return false;
        rows.put(d.account(), new OfflineDevice(d.account(), d.holder(), d.cardId(), d.deviceId(),
            d.installationDigest(), d.sessionId(), d.secretCipher(), d.enrolledAt(), d.lastContactAt(),
            d.expiresAt(), step));
        return true;
      });
    }

    Optional<OfflineDevice> byDeviceId(String id) {
      return rows.values().stream().filter(d -> d.deviceId().equals(id)).findFirst();
    }
  }

  static class MovingClock extends Clock {
    Instant now = START;
    @Override public ZoneId getZone() { return ZoneOffset.UTC; }
    @Override public Clock withZone(ZoneId zone) { return this; }
    @Override public Instant instant() { return now; }
  }

  private final Devices devices = new Devices();
  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final FamilyAccountRepository families = mock(FamilyAccountRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final SessionStanding sessions = mock(SessionStanding.class);
  private final ActionLimits limits = mock(ActionLimits.class);
  private final Notifier notifier = mock(Notifier.class);
  private final MovingClock clock = new MovingClock();
  private final OfflineCodeCipher cipher = new OfflineCodeCipher(OfflineCodeCipherTest.KEY);
  private final OfflineCodeService service = service(cipher);
  private final MemberScanService scans = new MemberScanService(repository, families, service, clock);
  private final UUID holder = UUID.randomUUID();
  private final UUID sara = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID phone = UUID.randomUUID();
  private final Card card = new Card(UUID.randomUUID(), "CODE-1234", "batch", CardStatus.ASSIGNED, holder, START, START, null);
  private Member member = new Member(holder, "JVX-000001", UUID.randomUUID(), START.minus(Duration.ofDays(30)),
      START.plus(Duration.ofDays(60)));

  private OfflineCodeService service(OfflineCodeCipher with) {
    return new OfflineCodeService(devices.repository, repository, families, with, actors, sessions, limits,
        new MembershipNotices(notifier), new TransactionTemplate(mock(PlatformTransactionManager.class)), clock,
        STEP, 1, Duration.ofDays(7));
  }

  @BeforeEach
  void aHolderWithAnActiveCard() {
    when(repository.member(holder)).thenAnswer(i -> Optional.of(member));
    when(repository.memberForUpdate(holder)).thenAnswer(i -> Optional.of(member));
    when(repository.cardOf(holder)).thenReturn(Optional.of(card));
    when(repository.card(card.id())).thenReturn(Optional.of(card));
    when(families.currentHolder(sara)).thenReturn(Optional.of(holder));
  }

  private EnrolledDevice enrol() {
    return service.enrol(holder, session, "MEMBER", new EnrolDeviceRequest(phone));
  }

  /** What the phone shows at its own idea of the time. */
  private static String code(EnrolledDevice device, Instant phoneClock) {
    return OfflineCodes.code(Base64.getUrlDecoder().decode(device.secret()), device.deviceId(),
        OfflineCodes.step(phoneClock, STEP));
  }

  private Optional<ScannedMember> scan(String code) {
    return scans.consumeQr(code, clock.instant());
  }

  private static void assertFails(Kind kind, String code, Runnable call) {
    var failure = assertThrows(DomainException.class, call::run);
    assertEquals(code, failure.code());
    assertEquals(kind, failure.kind());
  }

  @Test
  void enrolmentAnswersTheSecretOnceAndStoresItSealed() {
    var device = enrol();

    assertTrue(OfflineCodes.deviceId(device.deviceId()));
    assertEquals(32, Base64.getUrlDecoder().decode(device.secret()).length);
    assertEquals(30, device.stepSeconds());
    assertEquals(START, device.serverTime());
    assertEquals(START.plus(Duration.ofDays(7)), device.expiresAt());
    assertFalse(device.toString().contains(device.secret()));

    var row = devices.rows.get(holder);
    assertEquals(session, row.sessionId());
    assertEquals(card.id(), row.cardId());
    assertFalse(row.secretCipher().contains(device.secret()));
    assertFalse(row.installationDigest().contains(phone.toString()));
    assertArrayEquals(Base64.getUrlDecoder().decode(device.secret()),
        cipher.open(row.secretCipher(), row.deviceId() + "|" + holder + "|" + holder + "|" + card.id()).orElseThrow());
    assertTrue(cipher.open(row.secretCipher(), row.deviceId()).isEmpty(), "bound to the whole row, not the device id alone");
    verify(actors).requireRole(holder, session, "MEMBER");
    verify(repository).event(holder, holder, "OFFLINE_DEVICE_ENROLLED", START);
  }

  @Test
  void aCodeBuysOnceAndOnlyALaterStepBuysAgain() {
    var device = enrol();
    String code = code(device, clock.now);

    var scanned = scan(code).orElseThrow();
    assertEquals(holder, scanned.memberAccount());
    assertEquals(card.id(), scanned.cardId());
    assertNull(scanned.presentedBy());
    assertTrue(scanned.canTransact());
    verify(repository).holdMember(holder);

    assertTrue(scan(code).isEmpty(), "replayed");
    clock.now = START.plusSeconds(30);
    assertTrue(scan(code).isEmpty(), "replayed in the next step");
    assertTrue(scan(code(device, START.minusSeconds(30))).isEmpty(), "an earlier step after a later one");
    assertTrue(scan(code(device, clock.now)).isPresent(), "the next step is a new code");
  }

  @Test
  void onePhoneStepOfClockDifferenceIsAcceptedEachWay() {
    var device = enrol();
    assertTrue(scan(code(device, START.minusSeconds(60))).isEmpty(), "two steps behind");
    assertTrue(scan(code(device, START.plusSeconds(60))).isEmpty(), "two steps ahead");
    assertTrue(scan(code(device, START.minusSeconds(30))).isPresent(), "one step behind");
    assertTrue(scan(code(device, START)).isPresent());
    assertTrue(scan(code(device, START.plusSeconds(30))).isPresent(), "one step ahead");
    // The phone that ran ahead cannot fall back: every later code is still new.
    assertTrue(scan(code(device, START)).isEmpty());
    clock.now = START.plusSeconds(60);
    assertTrue(scan(code(device, START.plusSeconds(60))).isPresent());
  }

  @Test
  void forgedAndMalformedCodesAreRefused() {
    var device = enrol();
    String code = code(device, clock.now);
    byte[] other = new byte[32];
    assertTrue(scan(OfflineCodes.code(other, device.deviceId(), OfflineCodes.step(clock.now, STEP))).isEmpty(),
        "another secret");
    assertTrue(scan(OfflineCodes.code(Base64.getUrlDecoder().decode(device.secret()), "ffffffffffffffff",
        OfflineCodes.step(clock.now, STEP))).isEmpty(), "an unknown phone");
    char last = code.charAt(30) == 'A' ? 'B' : 'A';
    assertTrue(scan(code.substring(0, 30) + last + code.substring(31)).isEmpty(), "one character changed");
    assertTrue(scan("JX3.short").isEmpty());
    assertNull(devices.rows.get(holder).lastStep(), "a refused code uses nothing up");
    assertTrue(scan(code).isPresent());
  }

  @Test
  void theServerStopsThePhoneSevenDaysAfterItLastReported() {
    var device = enrol();
    clock.now = START.plus(Duration.ofDays(7)).minusSeconds(1);
    assertTrue(scan(code(device, clock.now)).isPresent(), "the last second");
    // A step later, so that the code is a new one and only the 7 days refuse it.
    clock.now = START.plus(Duration.ofDays(7)).plusSeconds(30);
    assertTrue(scan(code(device, clock.now)).isEmpty(), "day 8, whatever the phone's clock says");

    var status = service.contact(holder, session, "MEMBER", new DeviceContactRequest(device.deviceId()));
    assertEquals(clock.now, status.serverTime());
    assertEquals(clock.now.plus(Duration.ofDays(7)), status.expiresAt());
    assertEquals(device.deviceId(), status.deviceId());
    assertTrue(scan(code(device, clock.now)).isPresent(), "one report is enough");
  }

  @Test
  void validityNeverPassesTheEndOfTheMembership() {
    Instant end = START.plus(Duration.ofDays(3));
    member = new Member(holder, "JVX-000001", member.planId(), member.startsAt(), end);
    var device = enrol();
    assertEquals(end, device.expiresAt());

    clock.now = end;
    assertTrue(scan(code(device, clock.now)).isEmpty());
    assertFails(Kind.CONFLICT, "MEMBERSHIP_EXPIRED",
        () -> service.contact(holder, session, "MEMBER", new DeviceContactRequest(device.deviceId())));

    // Renewed while the phone was offline: the codes wait for one report (owner decision 2026-11-30).
    member = new Member(holder, "JVX-000001", member.planId(), member.startsAt(), end.plus(Duration.ofDays(180)));
    assertTrue(scan(code(device, clock.now)).isEmpty());
    service.contact(holder, session, "MEMBER", new DeviceContactRequest(device.deviceId()));
    assertTrue(scan(code(device, clock.now)).isPresent());
  }

  @Test
  void aTermThatEndedOrASuspendedCardIsToldToThePointOfSale() {
    var device = enrol();
    // Ended early by administration after the phone's last report.
    member = new Member(holder, "JVX-000001", member.planId(), member.startsAt(), START.plusSeconds(5));
    clock.now = START.plusSeconds(30);
    var expired = scan(code(device, clock.now)).orElseThrow();
    assertFalse(expired.termActive());
    assertFalse(expired.canTransact());

    member = new Member(holder, "JVX-000001", member.planId(), member.startsAt(), START.plus(Duration.ofDays(60)));
    when(repository.card(card.id())).thenReturn(Optional.of(
        new Card(card.id(), "CODE-1234", "batch", CardStatus.SUSPENDED, holder, START, START, START)));
    clock.now = START.plusSeconds(60);
    assertFalse(scan(code(device, clock.now)).orElseThrow().cardActive());

    when(repository.card(card.id())).thenReturn(Optional.of(
        new Card(card.id(), "CODE-1234", "batch", CardStatus.ASSIGNED, UUID.randomUUID(), START, START, null)));
    clock.now = START.plusSeconds(90);
    assertTrue(scan(code(device, clock.now)).isEmpty(), "the card is somebody else's now");
  }

  @Test
  void theEnrolmentEndsWithItsSignIn() {
    var device = enrol();
    when(sessions.ended(holder, session)).thenReturn(true);
    assertTrue(scan(code(device, clock.now)).isEmpty(), "signed out, replaced, PIN changed or account closed");
    assertNull(devices.rows.get(holder).lastStep());
    verify(sessions).ended(holder, session);

    // Another sign-in of the same account cannot keep the old phone alive.
    assertFails(Kind.CONFLICT, "OFFLINE_DEVICE_NOT_ENROLLED",
        () -> service.contact(holder, UUID.randomUUID(), "MEMBER", new DeviceContactRequest(device.deviceId())));
  }

  @Test
  void aNewEnrolmentEndsTheEarlierPhone() {
    var first = enrol();
    UUID secondSession = UUID.randomUUID();
    var second = service.enrol(holder, secondSession, "MEMBER", new EnrolDeviceRequest(UUID.randomUUID()));

    assertNotEquals(first.deviceId(), second.deviceId());
    assertNotEquals(first.secret(), second.secret());
    assertEquals(1, devices.rows.size());
    assertTrue(scan(code(first, clock.now)).isEmpty());
    assertTrue(scan(code(second, clock.now)).isPresent());
    assertFails(Kind.CONFLICT, "OFFLINE_DEVICE_NOT_ENROLLED",
        () -> service.contact(holder, secondSession, "MEMBER", new DeviceContactRequest(first.deviceId())));
    assertEquals(second.deviceId(),
        service.contact(holder, secondSession, "MEMBER", new DeviceContactRequest(second.deviceId())).deviceId());
  }

  @Test
  void theAccountHearsAboutANewPhoneButNotAboutTheSameOneSigningInAgain() {
    enrol();
    verify(notifier).notify(eq(holder), eq(Notifier.OFFLINE_DEVICE_ENROLLED), anyString(), anyString(), any(), eq(START));
    service.enrol(holder, UUID.randomUUID(), "MEMBER", new EnrolDeviceRequest(phone));
    verify(notifier, times(1)).notify(any(), any(), any(), any(), any(), any());
    service.enrol(holder, UUID.randomUUID(), "MEMBER", new EnrolDeviceRequest(UUID.randomUUID()));
    verify(notifier, times(2)).notify(any(), any(), any(), any(), any(), any());
  }

  @Test
  void aFamilyAccountEnrolsItsOwnPhoneForTheHoldersCard() {
    UUID saraSession = UUID.randomUUID();
    var holders = enrol();
    var device = service.enrol(sara, saraSession, "FAMILY_MEMBER", new EnrolDeviceRequest(UUID.randomUUID()));
    verify(actors).requireRole(sara, saraSession, "FAMILY_MEMBER");
    verify(notifier).notify(eq(sara), eq(Notifier.OFFLINE_DEVICE_ENROLLED), anyString(), anyString(), any(), any());
    assertEquals(2, devices.rows.size(), "one phone per account, not per card");

    var scanned = scan(code(device, clock.now)).orElseThrow();
    assertEquals(holder, scanned.memberAccount());
    assertEquals(card.id(), scanned.cardId());
    assertEquals(sara, scanned.presentedBy());
    assertNull(scan(code(holders, clock.now)).orElseThrow().presentedBy());

    // Removed by the holder: the row is dropped with the account, and a row left behind buys nothing either.
    when(families.currentHolder(sara)).thenReturn(Optional.empty());
    clock.now = START.plusSeconds(30);
    assertTrue(scan(code(device, clock.now)).isEmpty());
    assertFails(Kind.NOT_FOUND, "MEMBER_NOT_FOUND",
        () -> service.contact(sara, saraSession, "FAMILY_MEMBER", new DeviceContactRequest(device.deviceId())));
    when(families.currentHolder(sara)).thenReturn(Optional.of(UUID.randomUUID()));
    assertTrue(scan(code(device, clock.now)).isEmpty(), "never trusted across households");
  }

  @Test
  void enrolmentNeedsARunningTermAnActiveCardAndAMemberRole() {
    assertFails(Kind.FORBIDDEN, "FORBIDDEN",
        () -> service.enrol(holder, session, "PARTNER", new EnrolDeviceRequest(phone)));
    when(repository.cardOf(holder)).thenReturn(Optional.of(
        new Card(card.id(), "CODE-1234", "batch", CardStatus.SUSPENDED, holder, START, START, START)));
    assertFails(Kind.CONFLICT, "CARD_NOT_ACTIVE", this::enrol);
    member = new Member(holder, "JVX-000001", member.planId(), member.startsAt(), START);
    assertFails(Kind.CONFLICT, "MEMBERSHIP_EXPIRED", this::enrol);
    when(repository.memberForUpdate(holder)).thenReturn(Optional.empty());
    assertFails(Kind.NOT_FOUND, "MEMBER_NOT_FOUND", this::enrol);
    assertTrue(devices.rows.isEmpty());
    verifyNoInteractions(notifier);
  }

  @Test
  void enrolmentsAndReportsAreLimitedPerAccount() {
    when(limits.reserve(startsWith("offline-device:"), anyInt(), any())).thenReturn(0L, 120L);
    var device = enrol();
    verify(limits).reserve("offline-device:" + holder + ":" + session, 10, Duration.ofHours(24));
    var limited = assertThrows(DomainException.class, this::enrol);
    assertEquals(Kind.RATE_LIMITED, limited.kind());
    assertEquals(120, limited.retryAfterSeconds());
    assertEquals(device.deviceId(), devices.rows.get(holder).deviceId(), "a refused enrolment replaces nothing");

    when(limits.reserve(startsWith("offline-contact:"), anyInt(), any())).thenReturn(30L);
    assertEquals(Kind.RATE_LIMITED, assertThrows(DomainException.class,
        () -> service.contact(holder, session, "MEMBER", new DeviceContactRequest(device.deviceId()))).kind());
  }

  @Test
  void withoutTheEnvironmentKeyNothingIsEnrolledOrAccepted() {
    var device = enrol();
    var off = service(new OfflineCodeCipher(""));
    assertFails(Kind.UNAVAILABLE, "OFFLINE_CODE_NOT_CONFIGURED",
        () -> off.enrol(holder, session, "MEMBER", new EnrolDeviceRequest(phone)));
    assertFails(Kind.UNAVAILABLE, "OFFLINE_CODE_NOT_CONFIGURED",
        () -> off.contact(holder, session, "MEMBER", new DeviceContactRequest(device.deviceId())));
    assertTrue(off.consume(code(device, clock.now), clock.now).isEmpty());

    // A key that is not the one the secret was sealed with opens nothing.
    byte[] otherKey = new byte[32];
    otherKey[5] = 9;
    var rotated = service(new OfflineCodeCipher(Base64.getEncoder().encodeToString(otherKey)));
    assertTrue(rotated.consume(code(device, clock.now), clock.now).isEmpty());
  }

  @Test
  void aSecretThatNoLongerOpensSendsThePhoneBackToEnrolment() {
    var device = enrol();
    byte[] otherKey = new byte[32];
    otherKey[5] = 9;
    var rotated = service(new OfflineCodeCipher(Base64.getEncoder().encodeToString(otherKey)));
    assertFails(Kind.CONFLICT, "OFFLINE_DEVICE_NOT_ENROLLED",
        () -> rotated.contact(holder, session, "MEMBER", new DeviceContactRequest(device.deviceId())));

    // The sealed secret copied into another account's row opens for neither account.
    var row = devices.rows.get(holder);
    UUID thief = UUID.randomUUID();
    devices.rows.put(holder, new OfflineDevice(row.account(), thief, row.cardId(), row.deviceId(),
        row.installationDigest(), row.sessionId(), row.secretCipher(), row.enrolledAt(), row.lastContactAt(),
        row.expiresAt(), null));
    assertTrue(scan(code(device, clock.now)).isEmpty());
  }

  @Test
  void locksAreTakenInOneOrderAndNeverForAForgedCode() {
    var device = enrol();
    var enrolOrder = inOrder(repository, devices.repository, actors);
    enrolOrder.verify(repository).memberForUpdate(holder);
    enrolOrder.verify(devices.repository).ofAccountForUpdate(holder);
    enrolOrder.verify(actors).requireRole(holder, session, "MEMBER");
    enrolOrder.verify(devices.repository).replace(any());

    assertTrue(scan(OfflineCodes.code(new byte[32], device.deviceId(), OfflineCodes.step(clock.now, STEP))).isEmpty());
    assertTrue(scan(code(device, START.plusSeconds(600))).isEmpty(), "genuine, but far outside the steps");
    verify(repository, never()).holdMember(any());
    verify(devices.repository, never()).byDeviceIdForUpdate(any());
    verifyNoInteractions(sessions);

    assertTrue(scan(code(device, clock.now)).isPresent());
    var scanOrder = inOrder(repository, devices.repository, sessions);
    scanOrder.verify(repository).holdMember(holder);
    scanOrder.verify(devices.repository).byDeviceIdForUpdate(device.deviceId());
    scanOrder.verify(sessions).ended(holder, session);
    scanOrder.verify(devices.repository).useStep(eq(device.deviceId()), anyLong());
  }

  @Test
  void anotherSignInHasItsOwnEnrolmentAllowance() {
    UUID stolen = UUID.randomUUID();
    when(limits.reserve(eq("offline-device:" + holder + ":" + stolen), anyInt(), any())).thenReturn(3600L);
    assertEquals(Kind.RATE_LIMITED, assertThrows(DomainException.class,
        () -> service.enrol(holder, stolen, "MEMBER", new EnrolDeviceRequest(UUID.randomUUID()))).kind());
    assertNotNull(enrol().secret(), "the owner's new sign-in still enrols");
  }

  @Test
  void settingsOutsideTheSafeRangeStopTheStart() {
    for (Object[] bad : new Object[][] {{Duration.ofSeconds(5), 1, Duration.ofDays(7)},
        {Duration.ofSeconds(30), 9, Duration.ofDays(7)}, {Duration.ofSeconds(30), -1, Duration.ofDays(7)},
        {Duration.ofSeconds(30), 1, Duration.ZERO}})
      assertThrows(IllegalArgumentException.class, () -> new OfflineCodeService(devices.repository, repository, families,
          cipher, actors, sessions, limits, new MembershipNotices(notifier),
          new TransactionTemplate(mock(PlatformTransactionManager.class)), clock, (Duration) bad[0], (int) bad[1],
          (Duration) bad[2]));
  }
}
