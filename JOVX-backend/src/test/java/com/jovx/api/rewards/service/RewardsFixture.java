package com.jovx.api.rewards.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.rewards.InMemoryRewards;
import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.rewards.model.RewardRules;
import com.jovx.api.rewards.repository.RewardsRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AccountDirectory.AccountSummary;
import com.jovx.api.security.api.ErasedAccounts;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.function.Executable;

/** What every points store service test shares: the in-memory tables, a movable clock and the mocked neighbours. */
abstract class RewardsFixture {
  static final Instant START = Instant.parse("2026-12-18T10:00:00Z");

  /** A clock the test moves. */
  static final class MovableClock extends Clock {
    Instant now = START;

    @Override public ZoneId getZone() { return ZoneOffset.UTC; }
    @Override public Clock withZone(ZoneId zone) { return this; }
    @Override public Instant instant() { return now; }
  }

  final RewardsRepository repository = mock(RewardsRepository.class);
  final InMemoryRewards db = new InMemoryRewards().install(repository);
  final MovableClock clock = new MovableClock();
  final Notifier notifier = mock(Notifier.class);
  final AccountDirectory accounts = mock(AccountDirectory.class);
  final MemberRecords members = mock(MemberRecords.class);
  final ErasedAccounts erased = mock(ErasedAccounts.class);
  final RewardMemberLocks locks = new RewardMemberLocks(members, erased);
  final ImageStore images = mock(ImageStore.class);
  final RewardViews views = new RewardViews(repository, accounts, members, images);
  final RewardEvents events = new RewardEvents(notifier);
  final UUID actor = UUID.randomUUID(), session = UUID.randomUUID(), member = UUID.randomUUID();

  @BeforeEach
  void neighbours() {
    when(images.publicUrl(any())).thenAnswer(i -> "/api/v1/public/images/" + i.getArgument(0));
    when(images.configured()).thenReturn(true);
    when(notifier.notify(any(), any(), any(), any(), any(), any())).thenReturn(true);
    when(members.hold(any())).thenReturn(true);
    when(erased.erased(any())).thenReturn(false);
    when(accounts.summaries(any())).thenAnswer(i -> {
      var map = new HashMap<UUID, AccountSummary>();
      for (UUID id : i.<Collection<UUID>>getArgument(0))
        map.put(id, new AccountSummary(id, id.equals(member) ? "سارة" : "موظف", null, "ACTIVE", START));
      return map;
    });
    when(members.memberNumbers(any())).thenAnswer(i -> {
      var map = new HashMap<UUID, String>();
      for (UUID id : i.<Collection<UUID>>getArgument(0)) map.put(id, id.equals(member) ? "M-1001" : "M-2002");
      return map;
    });
  }

  static void fails(Kind kind, String code, Executable call) {
    var e = assertThrows(DomainException.class, call);
    assertEquals(code, e.code());
    assertEquals(kind, e.kind());
  }

  Product product(String name, long price, int stock, Visibility visibility) {
    var p = new Product(UUID.randomUUID(), UUID.randomUUID(), name, "وصف", null, price, stock, "فرع دمشق - الميدان", 3,
        visibility, actor, START.minusSeconds(3600), START.minusSeconds(3600));
    db.products.put(p.id(), p);
    return p;
  }

  /** A READY reservation made {@code agoDays} days before the clock, with the product's months. */
  Reservation reservation(UUID owner, Product p, Instant madeAt) {
    var last = RewardRules.lastDay(madeAt, p.pickupMonths());
    var r = new Reservation(UUID.randomUUID(), UUID.randomUUID(), owner, p.id(), p.name(), p.pointsPrice(),
        p.pickupPlace(), last, RewardRules.expiresAt(last), Status.READY, madeAt, null, null, null, null, null, null,
        null, null, null);
    db.reservations.put(r.id(), r);
    return r;
  }

  Reservation stored(UUID id) {
    return db.reservations.get(id);
  }

  Product stored(Product p) {
    return db.products.get(p.id());
  }
}
