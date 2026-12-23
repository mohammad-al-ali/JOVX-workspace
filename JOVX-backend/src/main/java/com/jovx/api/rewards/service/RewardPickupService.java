package com.jovx.api.rewards.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberScans;
import com.jovx.api.membership.api.MemberScans.ScannedMember;
import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.rewards.model.RewardRules;
import com.jovx.api.rewards.repository.RewardsRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.util.List;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Hand-over (owner decisions 2026-12-18). Staff holding {@code rewards.handover} (or SUPER_ADMIN) scan the member's app
 * code (JX2. / JX3.) or the printed card; only the card holder's own code is accepted (a code presented by a family
 * account is refused), and a member whose term ended or whose card is not active cannot collect. A valid scan lists the
 * member's READY reservations; the staff pick one and confirm the delivery with the scan's id: no recent scan, no
 * delivery. The delivery closes the reservation with the staff account, the time and the method and changes no points
 * or stock. A reservation past its deadline is refused even if the expiry job has not recorded it yet.
 */
@Service
@Profile("local-postgres")
public class RewardPickupService {
  static final String PERMISSION = "rewards.handover";
  private final RewardsRepository repository;
  private final AdministrationAccess admin;
  private final MemberScans scans;
  private final RewardMemberLocks locks;
  private final AccountDirectory accounts;
  private final RewardEvents events;
  private final RewardViews views;
  private final TransactionTemplate tx;
  private final Clock clock;

  public RewardPickupService(RewardsRepository repository, AdministrationAccess admin, MemberScans scans,
      RewardMemberLocks locks, AccountDirectory accounts, RewardEvents events, RewardViews views,
      @Qualifier("rewardsTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository;
    this.admin = admin;
    this.scans = scans;
    this.locks = locks;
    this.accounts = accounts;
    this.events = events;
    this.views = views;
    this.tx = tx;
    this.clock = clock;
  }

  /** An unknown, used or expired code, and an unknown or unsold card, are one answer: MEMBER_SCAN_INVALID. */
  public PickupScanView scan(UUID actor, UUID sid, PickupScanRequest request) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var now = clock.instant();
      String code = request.code().strip();
      boolean qr = code.startsWith(MemberScans.QR_PREFIX) || code.startsWith(MemberScans.OFFLINE_PREFIX);
      // Either way the member is held until the scan is stored, so an account deletion cannot run in between.
      ScannedMember member = (qr ? scans.consumeQr(code, now)
              : scans.byCard(code).flatMap(found -> scans.holdForSale(found.cardId())))
          .orElseThrow(() -> fail(Kind.INVALID, "MEMBER_SCAN_INVALID"));
      requireCanCollect(member);
      var scan = new Scan(UUID.randomUUID(), member.memberAccount(), member.cardId(), qr ? Method.QR : Method.CARD,
          actor, now, now.plus(RewardRules.SCAN_WINDOW));
      repository.insertScan(scan);
      var who = accounts.summaries(List.of(member.memberAccount())).get(member.memberAccount());
      var ready = repository.collectable(member.memberAccount(), now).stream()
          .map(r -> new PickupReservationView(r.id(), r.productName(), r.pointsPaid(), r.pickupPlace(), r.createdAt(),
              r.lastDay(), r.expiresAt())).toList();
      return new PickupScanView(scan.id(), scan.method().name(), scan.expiresAt(),
          new PickupMemberView(who == null ? "" : who.name(), member.memberNumber(), member.maskedCard()), ready);
    });
  }

  /**
   * Closes one READY reservation of the scanned member as DELIVERED. Repeating the call for a reservation this same
   * scan already delivered answers it again (a lost reply is safe to retry); any other delivered, expired or
   * cancelled reservation is a 409, so a reservation can never be delivered twice. Lock order (see
   * {@code RewardsRepository}): the member's advisory lock (the hold of {@code MemberScans}) and account row, then the
   * reservation. The scan is only read, and the reservation's state is checked again under its lock.
   */
  public AdminReservationView deliver(UUID actor, UUID sid, UUID scanId, UUID reservationId) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var now = clock.instant();
      var scan = repository.scan(scanId).filter(x -> x.scannedBy().equals(actor))
          .orElseThrow(() -> fail(Kind.NOT_FOUND, "SCAN_NOT_FOUND"));
      // The member first, as an account deletion takes them; held to the end of the delivery and read again (the term
      // or the card may have changed since the scan).
      var held = scans.holdForSale(scan.cardId());
      locks.lockAccountRow(scan.memberAccount());
      var current = repository.lockReservation(reservationId)
          .filter(r -> r.memberAccount().equals(scan.memberAccount()))
          .orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND"));
      if (current.status() == Status.DELIVERED && scan.id().equals(current.deliveryScanId()))
        return views.admin(current);
      if (!now.isBefore(scan.expiresAt())) throw fail(Kind.CONFLICT, "SCAN_EXPIRED");
      requireCanCollect(held.orElseThrow(() -> fail(Kind.CONFLICT, "CARD_NOT_ACTIVE")));
      switch (current.status()) {
        case DELIVERED -> throw fail(Kind.CONFLICT, "REWARD_ALREADY_DELIVERED");
        case EXPIRED -> throw fail(Kind.CONFLICT, "REWARD_EXPIRED");
        case CANCELLED -> throw fail(Kind.CONFLICT, "REWARD_CANCELLED");
        case READY -> { }
      }
      if (current.pastDeadline(now)) throw fail(Kind.CONFLICT, "REWARD_DEADLINE_PASSED");
      repository.markDelivered(reservationId, now, actor, scan.method(), scan.id());
      repository.audit(current.productId(), reservationId, actor, "RESERVATION_DELIVERED", scan.method().name(), now);
      var delivered = repository.reservation(reservationId).orElseThrow();
      events.delivered(delivered, now);
      return views.admin(delivered);
    });
  }

  /** A presented family account's code is not the holder's own code; an ended term or a stopped card cannot collect. */
  private static void requireCanCollect(ScannedMember member) {
    if (member.presentedBy() != null) throw fail(Kind.FORBIDDEN, "REWARD_FAMILY_CODE_NOT_ALLOWED");
    if (!member.termActive()) throw fail(Kind.CONFLICT, "MEMBERSHIP_EXPIRED");
    if (!member.cardActive()) throw fail(Kind.CONFLICT, "CARD_NOT_ACTIVE");
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
