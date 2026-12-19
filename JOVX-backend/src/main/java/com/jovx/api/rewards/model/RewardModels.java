package com.jovx.api.rewards.model;

import java.time.Instant;
import java.time.LocalDate;
import java.util.*;

/** Points store domain types. No storage or transport types here. */
public final class RewardModels {
  private RewardModels() {}

  public enum Visibility {
    PUBLISHED, HIDDEN;

    /** Empty for null, blank or unknown text; exact upper-case names only. */
    public static Optional<Visibility> parse(String text) {
      if (text == null) return Optional.empty();
      for (var v : values()) if (v.name().equals(text.strip())) return Optional.of(v);
      return Optional.empty();
    }
  }

  /** READY, then exactly one of the three final states. */
  public enum Status {
    READY, DELIVERED, EXPIRED, CANCELLED;

    public static Optional<Status> parse(String text) {
      if (text == null) return Optional.empty();
      for (var s : values()) if (s.name().equals(text.strip())) return Optional.of(s);
      return Optional.empty();
    }
  }

  /** How the member was identified at hand-over: the app's code, or the printed card. */
  public enum Method { QR, CARD }

  /**
   * A product of the store. imageKey is null until the first upload. stock is the quantity still available to
   * reserve. pickupMonths counts from the Damascus day of the reservation.
   */
  public record Product(
      UUID id,
      UUID requestId,
      String name,
      String description,
      String imageKey,
      long pointsPrice,
      int stock,
      String pickupPlace,
      int pickupMonths,
      Visibility visibility,
      UUID createdBy,
      Instant createdAt,
      Instant updatedAt) {}

  /** What administration sets on a product, already checked by {@link RewardRules}. */
  public record ProductDraft(String name, String description, long pointsPrice, int stock, String pickupPlace,
      int pickupMonths) {}

  /**
   * One reserved piece. productName, pointsPaid, pickupPlace, lastDay and expiresAt are frozen at reservation.
   * lastDay is the last Damascus day to collect; expiresAt the instant that day ends (exclusive, UTC).
   */
  public record Reservation(
      UUID id,
      UUID requestId,
      UUID memberAccount,
      UUID productId,
      String productName,
      long pointsPaid,
      String pickupPlace,
      LocalDate lastDay,
      Instant expiresAt,
      Status status,
      Instant createdAt,
      Instant reminderSentAt,
      Instant deliveredAt,
      UUID deliveredBy,
      Method deliveryMethod,
      UUID deliveryScanId,
      Instant expiredAt,
      Instant cancelledAt,
      UUID cancelledBy,
      String cancelReason) {
    /** Past its deadline: no longer collectable even before the expiry job has recorded it. */
    public boolean pastDeadline(Instant now) {
      return !now.isBefore(expiresAt);
    }
  }

  /** A hand-over scan: who scanned which member, how, and for how long it lets the scanner deliver. */
  public record Scan(UUID id, UUID memberAccount, UUID cardId, Method method, UUID scannedBy, Instant createdAt,
      Instant expiresAt) {}

  /** Administration's filters; every one optional. members: the accounts a member search matched. */
  public record ReservationFilter(Status status, UUID productId, Set<UUID> members, LocalDate lastDayFrom,
      LocalDate lastDayTo) {}

  public record ProductPage(List<Product> items, int total) {}

  public record ReservationPage(List<Reservation> items, int total) {}
}
