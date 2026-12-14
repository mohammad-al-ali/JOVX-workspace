package com.jovx.api.membership.model;

import java.time.*;
import java.time.temporal.ChronoUnit;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Pattern;

public final class MembershipModels {
  private MembershipModels() {}

  /** Calendar terms, "today" and reports follow Damascus time (plan decision 41). */
  public static final ZoneId DAMASCUS = ZoneId.of("Asia/Damascus");

  public static final Duration SCAN_TOKEN_LIFETIME = Duration.ofSeconds(60);

  public enum CardStatus { IN_STOCK, ASSIGNED, SUSPENDED }

  public enum PaymentMethod { CASH, TRANSFER, OTHER }

  public enum PaymentKind { SALE, RENEWAL }

  public enum MembershipState { ACTIVE, EXPIRED }

  public record Plan(
      UUID id, String name, long priceAmount, String currency, int durationMonths, int familySlots, boolean active) {}

  public record Member(UUID accountId, String memberNumber, UUID planId, Instant startsAt, Instant expiresAt) {}

  /** What staff narrow the member list by; null parts do not filter. Combined with AND. */
  public record MemberListFilter(
      String query, MembershipState state, Boolean activated, CardStatus cardStatus, UUID planId) {}

  /**
   * What the staff member list asks of the database. Every part is optional (null) and parts combine with AND.
   * Identity facts (name, phone, activation) belong to the security module, so they arrive as account-id sets:
   * {@code identityMatches} (null without a search text) are the accounts whose name or phone matches it, and
   * {@code pending} (null unless filtering on activation) are the member accounts that have not been activated.
   * {@code number} is the sanitized part of the search text that can match a member number.
   */
  public record MemberFilter(
      String number, Set<UUID> identityMatches, MembershipState state, Instant now, UUID planId,
      CardStatus card, Boolean activated, Set<UUID> pending) {}

  public record Card(
      UUID id, String code, String batch, CardStatus status, UUID member,
      Instant registeredAt, Instant assignedAt, Instant suspendedAt) {}

  public record Payment(
      UUID id, UUID requestId, UUID member, UUID planId, PaymentKind kind, long amount, String currency,
      PaymentMethod method, String reference, Instant previousExpiresAt, Instant newExpiresAt,
      UUID recordedBy, Instant createdAt) {}

  /**
   * A sign-in account the card holder created for the family (V27). A removed one keeps its row and no
   * longer takes a slot.
   */
  public record FamilyAccount(UUID accountId, UUID holder, UUID requestId, Instant createdAt, Instant removedAt) {}

  /** Pure birth-date rules; "today" is the Damascus calendar date. */
  public static final class BirthDates {
    public static final int MAX_AGE_YEARS = 120;

    private BirthDates() {}

    /** Before today, and not earlier than the same date {@value #MAX_AGE_YEARS} years ago. */
    public static boolean accepted(LocalDate birthDate, Instant now) {
      LocalDate today = LocalDate.ofInstant(now, DAMASCUS);
      return birthDate.isBefore(today) && !birthDate.isBefore(today.minusYears(MAX_AGE_YEARS));
    }
  }

  /** Pure membership-term rules. */
  public static final class Terms {
    /** Printed cards carry Base64 text in a PDF417 barcode, so '+', '/' and '=' are allowed (V10). */
    private static final Pattern CARD_CODE = Pattern.compile("[A-Za-z0-9._+/=-]{4,128}");

    private static final Pattern MEMBER_NUMBER =
        Pattern.compile("[Jj][Vv][Xx][\\s-]?(\\p{Nd}{1,15})");

    private Terms() {}

    /** Calendar months in Damascus time: 31 Jan + 1 month = end of February. */
    public static Instant end(Instant start, int months) {
      if (months < 1) throw new IllegalArgumentException("months");
      return ZonedDateTime.ofInstant(start, DAMASCUS).plusMonths(months).toInstant();
    }

    /** Renewal adds to the remaining period, or starts now when already expired (decision 51). */
    public static Instant renewalStart(Instant now, Instant currentExpiry) {
      return currentExpiry.isAfter(now) ? currentExpiry : now;
    }

    public static MembershipState state(Instant now, Instant expiresAt) {
      return now.isBefore(expiresAt) ? MembershipState.ACTIVE : MembershipState.EXPIRED;
    }

    /**
     * Damascus calendar days left in the term, rounded up: a started day counts as a whole one. So it
     * is 0 exactly when {@link #state} is EXPIRED, 1 during the last day (any time up to one calendar
     * day left), and N while more than N-1 and at most N days are left.
     */
    public static int daysRemaining(Instant now, Instant expiresAt) {
      if (state(now, expiresAt) == MembershipState.EXPIRED) return 0;
      var from = ZonedDateTime.ofInstant(now, DAMASCUS);
      long whole = ChronoUnit.DAYS.between(from, ZonedDateTime.ofInstant(expiresAt, DAMASCUS));
      return Math.toIntExact(from.plusDays(whole).toInstant().isBefore(expiresAt) ? whole + 1 : whole);
    }

    public static String memberNumber(long sequence) {
      if (sequence < 1) throw new IllegalArgumentException("sequence");
      // Locale.ROOT: an Arabic default locale would print Arabic-Indic digits.
      return String.format(java.util.Locale.ROOT, "JVX-%06d", sequence);
    }

    /**
     * What a member types to sign in ("jvx-42", "JVX 000042", Arabic-Indic digits) as the stored number,
     * or null when the text is not a member number. The JVX prefix is required so a local phone
     * number is never mistaken for one.
     */
    public static String typedMemberNumber(String raw) {
      if (raw == null) return null;
      var m = MEMBER_NUMBER.matcher(raw.strip());
      if (!m.matches()) return null;
      long sequence = 0;
      for (char c : m.group(1).toCharArray()) sequence = sequence * 10 + Character.digit(c, 10);
      return sequence < 1 ? null : memberNumber(sequence);
    }

    /** Codes come from the external printing system and are kept as printed, trimmed only. */
    public static String cardCode(String raw) {
      if (raw == null) return null;
      String code = raw.strip();
      return CARD_CODE.matcher(code).matches() ? code : null;
    }

    /** Only the last four characters leave the server for display. */
    public static String maskedCode(String code) {
      return code == null || code.length() <= 4 ? code : "•••• " + code.substring(code.length() - 4);
    }
  }
}
