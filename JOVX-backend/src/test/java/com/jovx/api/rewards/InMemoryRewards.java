package com.jovx.api.rewards;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.rewards.repository.RewardsRepository;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.AbstractPlatformTransactionManager;
import org.springframework.transaction.support.DefaultTransactionStatus;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The points store tables in memory behind a mocked {@link RewardsRepository}, with the same filters as the SQL, and a
 * transaction template that really rolls the tables back, so atomicity (a refused debit leaves no reservation and no
 * taken piece) is tested without a database. The SQL itself is covered by RewardsPostgresTest.
 */
public final class InMemoryRewards {
  public record Audit(UUID product, UUID reservation, UUID actor, String action, String detail) {}

  public Map<UUID, Product> products = new LinkedHashMap<>();
  public Map<UUID, Reservation> reservations = new LinkedHashMap<>();
  public Map<UUID, Scan> scans = new LinkedHashMap<>();
  public List<Audit> audits = new ArrayList<>();

  /** Empties every table (for a test that keeps one instance across tests). */
  public void clear() {
    products = new LinkedHashMap<>();
    reservations = new LinkedHashMap<>();
    scans = new LinkedHashMap<>();
    audits = new ArrayList<>();
  }

  /** Wires every repository method to these tables. */
  public InMemoryRewards install(RewardsRepository repository) {
    doAnswer(i -> products.put(i.<Product>getArgument(0).id(), i.getArgument(0))).when(repository).insertProduct(any());
    when(repository.productByRequest(any())).thenAnswer(i -> products.values().stream()
        .filter(p -> p.requestId().equals(i.getArgument(0))).findFirst());
    when(repository.product(any())).thenAnswer(i -> Optional.ofNullable(products.get(i.<UUID>getArgument(0))));
    when(repository.lockProduct(any())).thenAnswer(i -> Optional.ofNullable(products.get(i.<UUID>getArgument(0))));
    doAnswer(i -> {
      UUID id = i.getArgument(0);
      ProductDraft d = i.getArgument(1);
      var p = products.get(id);
      products.put(id, new Product(id, p.requestId(), d.name(), d.description(), p.imageKey(), d.pointsPrice(),
          d.stock(), d.pickupPlace(), d.pickupMonths(), p.visibility(), p.createdBy(), p.createdAt(), i.getArgument(2)));
      return null;
    }).when(repository).updateProduct(any(), any(), any());
    doAnswer(i -> {
      var p = products.get(i.<UUID>getArgument(0));
      products.put(p.id(), copy(p, p.imageKey(), p.stock(), i.getArgument(1), i.getArgument(2)));
      return null;
    }).when(repository).setVisibility(any(), any(), any());
    doAnswer(i -> {
      var p = products.get(i.<UUID>getArgument(0));
      products.put(p.id(), copy(p, i.getArgument(1), p.stock(), p.visibility(), i.getArgument(2)));
      return null;
    }).when(repository).setImage(any(), any(), any());
    doAnswer(i -> {
      var p = products.get(i.<UUID>getArgument(0));
      if (p.stock() > 0) products.put(p.id(), copy(p, p.imageKey(), p.stock() - 1, p.visibility(), i.getArgument(1)));
      return null;
    }).when(repository).takePiece(any(), any());
    doAnswer(i -> {
      var p = products.get(i.<UUID>getArgument(0));
      products.put(p.id(), copy(p, p.imageKey(), p.stock() + 1, p.visibility(), i.getArgument(1)));
      return null;
    }).when(repository).returnPiece(any(), any());
    when(repository.productPage(any(), any(), anyInt(), anyInt())).thenAnswer(i -> {
      Visibility v = i.getArgument(0);
      String search = i.getArgument(1);
      var all = products.values().stream().filter(p -> v == null || p.visibility() == v)
          .filter(p -> search == null || p.name().toLowerCase().contains(search.strip().toLowerCase()))
          .sorted(Comparator.comparing(Product::createdAt).reversed().thenComparing(Product::id)).toList();
      return new ProductPage(all.stream().skip(i.<Integer>getArgument(2)).limit(i.<Integer>getArgument(3)).toList(),
          all.size());
    });
    when(repository.publicPage(anyInt(), anyInt())).thenAnswer(i -> {
      var all = products.values().stream().filter(p -> p.visibility() == Visibility.PUBLISHED && p.stock() > 0)
          .sorted(Comparator.comparing(Product::createdAt).reversed().thenComparing(Product::id)).toList();
      return new ProductPage(all.stream().skip(i.<Integer>getArgument(0)).limit(i.<Integer>getArgument(1)).toList(),
          all.size());
    });
    doAnswer(i -> reservations.put(i.<Reservation>getArgument(0).id(), i.getArgument(0))).when(repository)
        .insertReservation(any());
    when(repository.reservationByRequest(any())).thenAnswer(i -> reservations.values().stream()
        .filter(r -> r.requestId().equals(i.getArgument(0))).findFirst());
    when(repository.reservation(any())).thenAnswer(i -> Optional.ofNullable(reservations.get(i.<UUID>getArgument(0))));
    when(repository.lockReservation(any())).thenAnswer(i -> Optional.ofNullable(reservations.get(i.<UUID>getArgument(0))));
    when(repository.collectable(any(), any())).thenAnswer(i -> reservations.values().stream()
        .filter(r -> r.memberAccount().equals(i.getArgument(0)) && r.status() == Status.READY
            && r.expiresAt().isAfter(i.getArgument(1)))
        .sorted(Comparator.comparing(Reservation::expiresAt).thenComparing(Reservation::id)).toList());
    when(repository.memberPage(any(), any(), anyInt(), anyInt())).thenAnswer(i -> page(
        new ReservationFilter(i.getArgument(1), null, Set.of(i.<UUID>getArgument(0)), null, null),
        i.getArgument(2), i.getArgument(3)));
    when(repository.adminPage(any(), anyInt(), anyInt())).thenAnswer(i -> page(i.getArgument(0), i.getArgument(1),
        i.getArgument(2)));
    doAnswer(i -> {
      var r = reservations.get(i.<UUID>getArgument(0));
      if (r.status() == Status.READY)
        reservations.put(r.id(), new Reservation(r.id(), r.requestId(), r.memberAccount(), r.productId(),
            r.productName(), r.pointsPaid(), r.pickupPlace(), r.lastDay(), r.expiresAt(), Status.DELIVERED,
            r.createdAt(), r.reminderSentAt(), i.getArgument(1), i.getArgument(2), i.getArgument(3), i.getArgument(4),
            null, null, null, null));
      return null;
    }).when(repository).markDelivered(any(), any(), any(), any(), any());
    doAnswer(i -> {
      var r = reservations.get(i.<UUID>getArgument(0));
      if (r.status() == Status.READY)
        reservations.put(r.id(), new Reservation(r.id(), r.requestId(), r.memberAccount(), r.productId(),
            r.productName(), r.pointsPaid(), r.pickupPlace(), r.lastDay(), r.expiresAt(), Status.EXPIRED,
            r.createdAt(), r.reminderSentAt(), null, null, null, null, i.getArgument(1), null, null, null));
      return null;
    }).when(repository).markExpired(any(), any());
    doAnswer(i -> {
      var r = reservations.get(i.<UUID>getArgument(0));
      if (r.status() == Status.READY)
        reservations.put(r.id(), new Reservation(r.id(), r.requestId(), r.memberAccount(), r.productId(),
            r.productName(), r.pointsPaid(), r.pickupPlace(), r.lastDay(), r.expiresAt(), Status.CANCELLED,
            r.createdAt(), r.reminderSentAt(), null, null, null, null, null, i.getArgument(1), i.getArgument(2),
            i.getArgument(3)));
      return null;
    }).when(repository).markCancelled(any(), any(), any(), any());
    when(repository.expired(any(), any(), anyInt())).thenAnswer(i -> reservations.values().stream()
        .filter(r -> r.status() == Status.READY && !r.expiresAt().isAfter(i.<Instant>getArgument(0)))
        .filter(r -> afterKey(r, i.getArgument(1)))
        .sorted(Comparator.comparing(Reservation::expiresAt).thenComparing(Reservation::id))
        .limit(i.<Integer>getArgument(2)).toList());
    when(repository.remindable(any(), any(), any(), anyInt())).thenAnswer(i -> reservations.values().stream()
        .filter(r -> r.status() == Status.READY && r.reminderSentAt() == null
            && r.expiresAt().isAfter(i.<Instant>getArgument(0)) && !r.lastDay().isAfter(i.<LocalDate>getArgument(1)))
        .filter(r -> afterKey(r, i.getArgument(2)))
        .sorted(Comparator.comparing(Reservation::expiresAt).thenComparing(Reservation::id))
        .limit(i.<Integer>getArgument(3)).toList());
    when(repository.markReminded(any(), any())).thenAnswer(i -> {
      var r = reservations.get(i.<UUID>getArgument(0));
      if (r.status() != Status.READY || r.reminderSentAt() != null) return false;
      reservations.put(r.id(), new Reservation(r.id(), r.requestId(), r.memberAccount(), r.productId(),
          r.productName(), r.pointsPaid(), r.pickupPlace(), r.lastDay(), r.expiresAt(), r.status(), r.createdAt(),
          i.getArgument(1), null, null, null, null, null, null, null, null));
      return true;
    });
    when(repository.lockReady(any())).thenAnswer(i -> reservations.values().stream()
        .filter(r -> r.memberAccount().equals(i.getArgument(0)) && r.status() == Status.READY)
        .sorted(Comparator.comparing(Reservation::id)).toList());
    doAnswer(i -> {
      for (var r : List.copyOf(reservations.values()))
        if (r.memberAccount().equals(i.getArgument(0)) && r.cancelReason() != null)
          reservations.put(r.id(), new Reservation(r.id(), r.requestId(), r.memberAccount(), r.productId(),
              r.productName(), r.pointsPaid(), r.pickupPlace(), r.lastDay(), r.expiresAt(), r.status(), r.createdAt(),
              r.reminderSentAt(), r.deliveredAt(), r.deliveredBy(), r.deliveryMethod(), r.deliveryScanId(),
              r.expiredAt(), r.cancelledAt(), r.cancelledBy(), null));
      return null;
    }).when(repository).clearCancelReasons(any());
    doAnswer(i -> {
      scans.values().removeIf(s -> s.memberAccount().equals(i.getArgument(0)) && reservations.values().stream()
          .noneMatch(r -> s.id().equals(r.deliveryScanId())));
      return null;
    }).when(repository).deleteUnusedScans(any());
    doAnswer(i -> scans.put(i.<Scan>getArgument(0).id(), i.getArgument(0))).when(repository).insertScan(any());
    when(repository.scan(any())).thenAnswer(i -> Optional.ofNullable(scans.get(i.<UUID>getArgument(0))));
    doAnswer(i -> audits.add(new Audit(i.getArgument(0), i.getArgument(1), i.getArgument(2), i.getArgument(3),
        i.getArgument(4)))).when(repository).audit(any(), any(), any(), any(), any(), any());
    return this;
  }

  /** The keyset of the SQL: after the cursor row in (expiresAt, id) order; no cursor means from the start. */
  private static boolean afterKey(Reservation r, Reservation after) {
    if (after == null) return true;
    int byTime = r.expiresAt().compareTo(after.expiresAt());
    return byTime > 0 || (byTime == 0 && r.id().compareTo(after.id()) > 0);
  }

  private ReservationPage page(ReservationFilter f, int offset, int limit) {
    var all = reservations.values().stream()
        .filter(r -> f.status() == null || r.status() == f.status())
        .filter(r -> f.productId() == null || r.productId().equals(f.productId()))
        .filter(r -> f.members() == null || f.members().contains(r.memberAccount()))
        .filter(r -> f.lastDayFrom() == null || !r.lastDay().isBefore(f.lastDayFrom()))
        .filter(r -> f.lastDayTo() == null || !r.lastDay().isAfter(f.lastDayTo()))
        .sorted(Comparator.comparing(Reservation::createdAt).reversed().thenComparing(Reservation::id)).toList();
    return new ReservationPage(all.stream().skip(offset).limit(limit).toList(), all.size());
  }

  private static Product copy(Product p, String image, int stock, Visibility visibility, Instant now) {
    return new Product(p.id(), p.requestId(), p.name(), p.description(), image, p.pointsPrice(), stock, p.pickupPlace(),
        p.pickupMonths(), visibility, p.createdBy(), p.createdAt(), now);
  }

  /** A transaction template that restores the tables when the work fails, as a database rolls back. */
  public TransactionTemplate transactions() {
    return new TransactionTemplate(new AbstractPlatformTransactionManager() {
      private Snapshot snapshot;

      @Override protected Object doGetTransaction() { return new Object(); }
      @Override protected void doBegin(Object transaction, TransactionDefinition definition) {
        snapshot = new Snapshot(new LinkedHashMap<>(products), new LinkedHashMap<>(reservations),
            new LinkedHashMap<>(scans), new ArrayList<>(audits));
      }
      @Override protected void doCommit(DefaultTransactionStatus status) { snapshot = null; }
      @Override protected void doRollback(DefaultTransactionStatus status) {
        products = snapshot.products;
        reservations = snapshot.reservations;
        scans = snapshot.scans;
        audits = snapshot.audits;
        snapshot = null;
      }
    });
  }

  private record Snapshot(Map<UUID, Product> products, Map<UUID, Reservation> reservations, Map<UUID, Scan> scans,
      List<Audit> audits) {}
}
